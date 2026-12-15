-- Executar o arquivo inteiro após as duas listas, em uma base de testes.
BEGIN;
SET LOCAL plpgsql.check_asserts = on;

DO $$
DECLARE
    horario TIMESTAMP := LOCALTIMESTAMP + INTERVAL '7 days';
    nova INTEGER;
    total BIGINT;
BEGIN
    CALL cadastrar_sessao(1, 1, 1, horario, 200);
    SELECT id INTO STRICT nova FROM sessoes
    WHERE paciente_id = 1 AND terapeuta_id = 1 AND sala_id = 1
      AND data_hora = horario AND valor = 200 AND status = 'agendada';

    CALL aplicar_desconto_sessao(nova, 10);
    ASSERT (SELECT valor = 180 FROM sessoes WHERE id = nova);
    DELETE FROM sessoes WHERE id = nova;
    ASSERT EXISTS (SELECT 1 FROM log_sessoes_deletadas
        WHERE sessao_id = nova AND paciente_id = 1 AND terapeuta_id = 1
          AND data_hora = horario AND valor = 180 AND status = 'agendada'
          AND data_exclusao IS NOT NULL);
    RAISE NOTICE 'OK - cadastro, desconto e histórico de exclusão.';

    SELECT count(*) INTO total FROM log_trocas_convenio WHERE paciente_id = 1;
    CALL trocar_convenio(1, 2);
    UPDATE pacientes SET convenio_id = 2 WHERE id = 1;
    UPDATE pacientes SET convenio_id = NULL WHERE id = 1;
    UPDATE pacientes SET convenio_id = NULL WHERE id = 1;
    CALL trocar_convenio(1, 1);

    ASSERT (SELECT count(*) = total + 3 FROM log_trocas_convenio WHERE paciente_id = 1);
    ASSERT (SELECT array_agg(convenio_anterior ORDER BY id) = ARRAY[1,2,NULL]
               AND array_agg(convenio_novo ORDER BY id) = ARRAY[2,NULL,1]
               AND bool_and(data_troca IS NOT NULL)
            FROM (SELECT * FROM log_trocas_convenio WHERE paciente_id = 1
                  ORDER BY id DESC LIMIT 3) AS ultimas);
    RAISE NOTICE 'OK - três trocas registradas e duas repetições ignoradas.';
END;
$$;

-- Cada bloco deve gerar a exceção indicada. Uma falha inesperada interrompe o teste.
DO $$
BEGIN
    BEGIN
        UPDATE sessoes SET status = 'cancelada' WHERE id = 1;
        ASSERT false, 'Cancelamento indevido';
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM = 'Não é possível cancelar uma sessão já realizada.';
    END;
    ASSERT (SELECT status = 'realizada' FROM sessoes WHERE id = 1);

    BEGIN
        CALL aplicar_desconto_sessao(1, 10);
        ASSERT false, 'Desconto em sessão realizada';
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM LIKE 'Só é possível%';
    END;

    BEGIN
        CALL cadastrar_sessao(1, 1, 1, LOCALTIMESTAMP - INTERVAL '1 day', 200);
        ASSERT false, 'Data passada aceita';
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM LIKE 'Informe uma data%';
    END;

    BEGIN
        CALL trocar_convenio(1, 1);
        ASSERT false, 'Troca repetida aceita';
    EXCEPTION WHEN raise_exception THEN
        ASSERT SQLERRM LIKE 'O paciente já%';
    END;
    RAISE NOTICE 'OK - cancelamento e chamadas inválidas bloqueados.';
END;
$$;
ROLLBACK;
