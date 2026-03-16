-- =============================================================
-- MASTER ETL PIPELINE
-- Author: Geethasree Manikonda
-- Description: Full end-to-end pipeline runner.
--              Executes Bronze → Silver → Gold in sequence.
--              Run this script to refresh the entire warehouse.
-- =============================================================

DO $$
DECLARE
    v_pipeline_start TIMESTAMP := CURRENT_TIMESTAMP;
BEGIN
    RAISE NOTICE '';
    RAISE NOTICE '##############################################';
    RAISE NOTICE '#   SQL DATA WAREHOUSE — FULL ETL PIPELINE  #';
    RAISE NOTICE '#   Started: %                #', v_pipeline_start;
    RAISE NOTICE '##############################################';
    RAISE NOTICE '';

    -- ── STEP 1: BRONZE (Raw Ingestion) ────────────────────────
    RAISE NOTICE '[ Step 1/3 ] BRONZE — Loading raw data...';
    CALL bronze.load_all();
    RAISE NOTICE '[ Step 1/3 ] BRONZE — COMPLETE';
    RAISE NOTICE '';

    -- ── STEP 2: SILVER (Clean & Transform) ────────────────────
    RAISE NOTICE '[ Step 2/3 ] SILVER — Transforming data...';
    CALL silver.transform_all();
    RAISE NOTICE '[ Step 2/3 ] SILVER — COMPLETE';
    RAISE NOTICE '';

    -- ── STEP 3: GOLD (Star Schema) ────────────────────────────
    RAISE NOTICE '[ Step 3/3 ] GOLD — Loading dimensions & facts...';
    CALL gold.load_all();
    RAISE NOTICE '[ Step 3/3 ] GOLD — COMPLETE';
    RAISE NOTICE '';

    RAISE NOTICE '##############################################';
    RAISE NOTICE '#   PIPELINE COMPLETE                        #';
    RAISE NOTICE '#   Total runtime: %ms          #',
        EXTRACT(MILLISECONDS FROM CURRENT_TIMESTAMP - v_pipeline_start);
    RAISE NOTICE '##############################################';
END;
$$;
