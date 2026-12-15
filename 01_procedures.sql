-- Banco de Dados II | Lista de procedures | PostgreSQL

-- 1. Aplicar desconto somente em sessões agendadas.
CREATE OR REPLACE PROCEDURE aplicar_desconto_sessao(
    p_sessao_id INTEGER, p_percentual NUMERIC
)
LANGUAGE plpgsql AS $$
DECLARE
    v_status sessoes.status%TYPE;
    v_valor sessoes.valor%TYPE;
    v_final sessoes.valor%TYPE;
BEGIN
    SELECT status, valor INTO v_status, v_valor
    FROM sessoes WHERE id = p_sessao_id FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Sessão % não encontrada.', p_sessao_id;
    END IF;
    IF v_status <> 'agendada' THEN
        RAISE EXCEPTION 'Só é possível aplicar desconto em sessão agendada.';
    END IF;
    IF p_percentual IS NULL OR p_percentual NOT BETWEEN 1 AND 100 THEN
        RAISE EXCEPTION 'O desconto deve estar entre 1 e 100 por cento.';
    END IF;

    v_final := ROUND(v_valor * (100 - p_percentual) / 100, 2);
    IF v_final < 50 THEN
        RAISE EXCEPTION 'O valor final deve ser de pelo menos R$ 50,00.';
    END IF;

    UPDATE sessoes SET valor = v_final WHERE id = p_sessao_id;
END;
$$;

-- 2. Cadastrar sessão com a duração padrão da tabela.
CREATE OR REPLACE PROCEDURE cadastrar_sessao(
    p_paciente_id INTEGER, p_terapeuta_id INTEGER, p_sala_id INTEGER,
    p_data_hora TIMESTAMP, p_valor NUMERIC
)
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pacientes WHERE id = p_paciente_id) THEN
        RAISE EXCEPTION 'Paciente % não encontrado.', p_paciente_id;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM terapeutas WHERE id = p_terapeuta_id) THEN
        RAISE EXCEPTION 'Terapeuta % não encontrado.', p_terapeuta_id;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM salas WHERE id = p_sala_id) THEN
        RAISE EXCEPTION 'Sala % não encontrada.', p_sala_id;
    END IF;
    IF p_data_hora IS NULL OR p_data_hora < clock_timestamp()::timestamp THEN
        RAISE EXCEPTION 'Informe uma data e hora que não estejam no passado.';
    END IF;
    -- A coluna valor armazena centavos.
    IF p_valor IS NULL OR ROUND(p_valor, 2) <= 0 OR p_valor = 'NaN'::numeric THEN
        RAISE EXCEPTION 'O valor da sessão deve ser maior que zero.';
    END IF;

    INSERT INTO sessoes (paciente_id, terapeuta_id, sala_id, data_hora, valor, status)
    VALUES (p_paciente_id, p_terapeuta_id, p_sala_id, p_data_hora, p_valor, 'agendada');
END;
$$;

-- 3. Vincular o paciente a outro convênio existente.
CREATE OR REPLACE PROCEDURE trocar_convenio(
    p_paciente_id INTEGER, p_convenio_novo_id INTEGER
)
LANGUAGE plpgsql AS $$
DECLARE
    v_atual pacientes.convenio_id%TYPE;
BEGIN
    SELECT convenio_id INTO v_atual
    FROM pacientes WHERE id = p_paciente_id FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Paciente % não encontrado.', p_paciente_id;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM convenios WHERE id = p_convenio_novo_id) THEN
        RAISE EXCEPTION 'Convênio % não encontrado.', p_convenio_novo_id;
    END IF;
    IF v_atual = p_convenio_novo_id THEN
        RAISE EXCEPTION 'O paciente já está vinculado a esse convênio.';
    END IF;

    UPDATE pacientes SET convenio_id = p_convenio_novo_id WHERE id = p_paciente_id;
END;
$$;
