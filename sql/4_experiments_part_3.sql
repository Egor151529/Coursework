
SELECT exp, metric, cfg, param,
	round(recall::numeric, 4) AS recall,
	round(p50_ms::numeric, 3) AS p50_ms,
	round(p95_ms::numeric, 3) AS p95_ms,
	round(qps::numeric, 0) AS qps
FROM results ORDER BY exp, metric, cfg, param;