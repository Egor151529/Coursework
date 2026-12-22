-- =====================================================================
-- Эксперименты (всё считается внутри PostgreSQL):
--   A_metric : сравнение метрик l2 / cosine / ip / l1 при HNSW(m=16, ef_construction=64),
--              перебор ef_search = 10..320
--   B_params : сравнение параметров индекса (m, ef_construction) для метрики l2
--   C_ivf    : базовая линия IVFFlat (l2), перебор probes
--   точный перебор (exact) для каждой метрики - ориентир по latency
-- Параметры:  psql -v nq=1000 -v exact_nq=200 -f 04_experiments.sql
-- Время выполнения для 100k x 128 - порядка 15-40 минут (зависит от CPU).
-- =====================================================================

SET maintenance_work_mem = '1GB';
SET max_parallel_maintenance_workers = 4;
SET max_parallel_workers_per_gather = 0;
SET jit = off;

CREATE OR REPLACE PROCEDURE run_experiments(p_nq int DEFAULT 1000, p_exact_nq int DEFAULT 200)
LANGUAGE plpgsql AS $$
DECLARE
    mtr text;
    ef int;
    pr int;
    i int;
    m_arr int[] := ARRAY[8, 16, 32, 32];
    c_arr int[] := ARRAY[64, 200, 64, 200];
    lists int;
BEGIN
    TRUNCATE bench_raw, index_log;
    COMMIT;

    -- ---------- Эксперимент A: метрики расстояния ----------
    FOREACH mtr IN ARRAY ARRAY['l2', 'cosine', 'ip', 'l1'] LOOP
        EXECUTE 'DROP INDEX IF EXISTS items_ann_idx';
        PERFORM bench('A_metric', mtr, 'exact', 'exact', 0, 10, 30, p_exact_nq);
		
        CALL make_hnsw('A_metric', mtr, 16, 64);
        FOREACH ef IN ARRAY ARRAY[10, 20, 40, 80, 160, 320] LOOP
            PERFORM bench('A_metric', mtr, 'hnsw_m16_efc64', 'hnsw', ef, 10, 30, p_nq);
        END LOOP;
        COMMIT;
        RAISE NOTICE 'A_metric / % готово', mtr;
    END LOOP;

    -- ---------- Эксперимент B: параметры индекса HNSW (метрика l2) ----------
    -- конфигурация m=16, ef_construction=64 уже измерена в A_metric/l2
    FOR i IN 1 .. array_length(m_arr, 1) LOOP
        CALL make_hnsw('B_params', 'l2', m_arr[i], c_arr[i]);
        FOREACH ef IN ARRAY ARRAY[10, 20, 40, 80, 160, 320] LOOP
            PERFORM bench('B_params', 'l2', format('hnsw_m%s_efc%s', m_arr[i], c_arr[i]), 'hnsw', ef, 10, 30, p_nq);
        END LOOP;
        COMMIT;
        RAISE NOTICE 'B_params m=% efc=% готово', m_arr[i], c_arr[i];
    END LOOP;

    -- ---------- Эксперимент C: IVFFlat как базовая линия (метрика l2) ----------
    lists := round(sqrt((SELECT count(*) FROM items)))::int;
    CALL make_ivfflat('C_ivf', 'l2', lists);
    FOREACH pr IN ARRAY ARRAY[1, 2, 5, 10, 20, 40, 80] LOOP
        PERFORM bench('C_ivf', 'l2', format('ivfflat_l%s', lists), 'ivfflat', pr, 10, 30, p_nq);
    END LOOP;
    COMMIT;

    EXECUTE 'DROP INDEX IF EXISTS items_ann_idx';
    COMMIT;
END
$$;

CALL run_experiments(100, 100);

SELECT exp, metric, cfg, param,
	round(recall::numeric, 4) AS recall,
	round(p50_ms::numeric, 3) AS p50_ms,
	round(p95_ms::numeric, 3) AS p95_ms,
	round(qps::numeric, 0) AS qps
FROM results ORDER BY exp, metric, cfg, param;
