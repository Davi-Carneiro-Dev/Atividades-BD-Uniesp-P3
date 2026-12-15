-- Banco de Dados II | Lista de triggers | PostgreSQL

-- 1. Impedir a mudança direta de realizada para cancelada.
CREATE OR REPLACE FUNCTION impedir_cancelamento_realizada()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'Não é possível cancelar uma sessão já realizada.';
END;
$$;

DROP TRIGGER IF EXISTS trg_impedir_cancelamento ON sessoes;
CREATE TRIGGER trg_impedir_cancelamento
BEFORE UPDATE OF status ON sessoes
FOR EACH ROW
WHEN (OLD.status = 'realizada' AND NEW.status = 'cancelada')
EXECUTE FUNCTION impedir_cancelamento_realizada();

-- 2. Manter o histórico mesmo quando um dos convênios for NULL.
CREATE TABLE IF NOT EXISTS log_trocas_convenio (
    id SERIAL PRIMARY KEY,
    paciente_id INTEGER NOT NULL,
    convenio_anterior INTEGER,
    convenio_novo INTEGER,
    data_troca TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE OR REPLACE FUNCTION registrar_troca_convenio()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO log_trocas_convenio (paciente_id, convenio_anterior, convenio_novo)
    VALUES (NEW.id, OLD.convenio_id, NEW.convenio_id);
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_troca_convenio ON pacientes;
CREATE TRIGGER trg_troca_convenio
AFTER UPDATE ON pacientes
FOR EACH ROW
WHEN (OLD.convenio_id IS DISTINCT FROM NEW.convenio_id)
EXECUTE FUNCTION registrar_troca_convenio();

-- 3. Copiar os dados da sessão excluída. O ID histórico não pode
-- depender de uma chave estrangeira para a linha que acabou de sair.
CREATE TABLE IF NOT EXISTS log_sessoes_deletadas (
    id SERIAL PRIMARY KEY,
    sessao_id INTEGER NOT NULL,
    paciente_id INTEGER NOT NULL,
    terapeuta_id INTEGER NOT NULL,
    data_hora TIMESTAMP NOT NULL,
    valor NUMERIC(8,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    data_exclusao TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE OR REPLACE FUNCTION registrar_sessao_deletada()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO log_sessoes_deletadas
        (sessao_id, paciente_id, terapeuta_id, data_hora, valor, status)
    VALUES
        (OLD.id, OLD.paciente_id, OLD.terapeuta_id, OLD.data_hora, OLD.valor, OLD.status);
    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_sessao_deletada ON sessoes;
CREATE TRIGGER trg_sessao_deletada
AFTER DELETE ON sessoes
FOR EACH ROW EXECUTE FUNCTION registrar_sessao_deletada();
