-- GRAZ-167: tipo de exercicio e prescricao por tipo.
--
-- Exercicio de cardio ou mobilidade nao tem series, repeticoes nem carga.
-- O tipo mora no exercicio; a prescricao em `treino_exercicio` passa a ter a
-- forma do tipo:
--   musculacao -> series, repeticoes e carga          (como era)
--   cardio     -> duracao_minutos
--   mobilidade -> series e duracao_segundos
-- Exercicios que ja existem ficam como `musculacao`; o tipo nao muda depois
-- (a regra e da API; aqui so a forma da linha e garantida).
BEGIN;

ALTER TABLE exercicio
    ADD COLUMN tipo VARCHAR(15) NOT NULL DEFAULT 'musculacao',
    ADD CONSTRAINT ck_exercicio_tipo
        CHECK (tipo IN ('musculacao','cardio','mobilidade'));

ALTER TABLE treino_exercicio
    ALTER COLUMN series     DROP NOT NULL,
    ALTER COLUMN repeticoes DROP NOT NULL,
    ALTER COLUMN carga      DROP NOT NULL,
    ADD COLUMN duracao_minutos  INT,
    ADD COLUMN duracao_segundos INT,
    ADD CONSTRAINT ck_treino_exercicio_duracao_minutos
        CHECK (duracao_minutos  > 0),
    ADD CONSTRAINT ck_treino_exercicio_duracao_segundos
        CHECK (duracao_segundos > 0),
    ADD CONSTRAINT ck_treino_exercicio_prescricao CHECK (
        -- musculacao
        (series IS NOT NULL AND repeticoes IS NOT NULL AND carga IS NOT NULL
            AND duracao_minutos IS NULL AND duracao_segundos IS NULL)
        -- cardio
        OR (duracao_minutos IS NOT NULL AND series IS NULL
            AND repeticoes IS NULL AND carga IS NULL
            AND duracao_segundos IS NULL)
        -- mobilidade
        OR (series IS NOT NULL AND duracao_segundos IS NOT NULL
            AND repeticoes IS NULL AND carga IS NULL
            AND duracao_minutos IS NULL)
    );

COMMIT;
