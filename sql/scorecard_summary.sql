-- Headline numbers of the report, recomputed in BigQuery from the dbt marts.
-- Used to cross-check the Power BI cards (evaluated buildings, flagged buildings,
-- excess GWh and $, median CV(RMSE), share of buildings with a reliable model).
-- Replace <project> with your own GCP project id.

with s as (
    select s.*, d.is_parking
    from `<project>.dbt_tuludag_marts.fct_building_scorecard` s
    join `<project>.dbt_tuludag_marts.dim_building` d using (building_id)
)
select
    countif(has_full_year)                                        as degerlendirilen,      -- buildings with a full year
    countif(is_flagged)                                           as isaretli,             -- flagged buildings
    round(sum(if(is_flagged, excess_kwh, 0)) / 1e6, 2)            as israf_gwh,            -- excess consumption, GWh
    round(sum(if(is_flagged, excess_usd, 0)), 0)                  as israf_usd,            -- cost of the excess, $
    round(safe_divide(sum(if(is_flagged, excess_kwh, 0)),
                      sum(if(is_flagged, expected_kwh, 0))), 3)   as isaretli_fazla_pct,   -- excess vs expected, flagged buildings
    (select distinct round(percentile_cont(cv_rmse, 0.5) over (), 3)
       from s where has_full_year)                                as medyan_cv,            -- median model error
    round(safe_divide(countif(has_full_year and cv_rmse < 0.25),
                      countif(has_full_year)), 3)                 as guvenilir_pay,        -- share with CV(RMSE) < 25%
    countif(is_flagged and is_parking)                            as isaretli_otopark,     -- flagged parking structures
    max(model_run_at)                                             as model_run_at
from s;
