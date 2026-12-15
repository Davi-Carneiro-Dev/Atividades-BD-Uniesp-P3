# Banco de Dados II — Procedures e triggers

UNIESP · P3 · 2026.2

Exercícios em PL/pgSQL para o banco de um consultório de psicologia. Testados no PostgreSQL 18.6.

## Como executar no pgAdmin

Abra a ferramenta de consulta no banco de testes. Execute cada arquivo inteiro, na ordem abaixo, com a confirmação automática de transações ativada.

1. [Base de exemplo](00_base_exemplo.sql) — use apenas em banco vazio. Se já carregou a estrutura e os dados da aula, pule esta etapa.
2. [Lista de procedures](01_procedures.sql) — cria as três rotinas de desconto, cadastro e troca de convênio.
3. [Lista de triggers](02_triggers.sql) — cria as duas tabelas de histórico e os três gatilhos. Na primeira execução, os avisos de que os gatilhos ainda não existem são esperados.
4. [Testes](03_testes.sql) — confira as três mensagens de sucesso na aba Mensagens. O ROLLBACK desfaz as alterações nos registros. As sequências de IDs podem avançar.

Os testes pressupõem os dados iniciais da aula ou da amostra, com o paciente 1 vinculado ao convênio 1, o convênio 2 disponível, terapeuta e sala 1 cadastrados e a sessão 1 realizada.

## O que os testes conferem

- Uma sessão agendada para daqui a sete dias passa de R$ 200,00 para R$ 180,00 após 10% de desconto. Ao excluir essa sessão sem prontuário, o histórico preserva o valor atualizado e os demais dados da sessão.
- O paciente troca o convênio 1 pelo 2, passa a particular e retorna ao 1. A comparação com `IS DISTINCT FROM` detecta as mudanças envolvendo `NULL` e ignora valores repetidos.
- A tentativa de cancelar uma sessão realizada gera erro. As procedures também rejeitam desconto nessa sessão, agendamento no passado e troca para o mesmo convênio.

O cadastro usa a duração padrão de 50 minutos. A troca por procedure exige um convênio existente. Para simular a passagem a particular, o teste atualiza diretamente o campo `convenio_id` para `NULL`.
