-- A data de origem identifica a ocorrência mesmo após reagendar a aula.
BEGIN;

ALTER TABLE aula ADD COLUMN data_recorrencia DATE;

-- Preserva as aulas recorrentes já cadastradas. Se houver mais de uma
-- aula para o mesmo cronograma e dia, a primeira representa a ocorrência.
WITH ocorrencias AS (
    SELECT DISTINCT ON (id_cronograma, data) id_aula
    FROM aula
    WHERE id_cronograma IS NOT NULL
    ORDER BY id_cronograma, data, id_aula
)
UPDATE aula AS a
SET data_recorrencia = a.data
FROM ocorrencias AS o
WHERE a.id_aula = o.id_aula;

CREATE UNIQUE INDEX uq_aula_ocorrencia_cronograma
    ON aula (id_cronograma, data_recorrencia)
    WHERE data_recorrencia IS NOT NULL;

COMMIT;
