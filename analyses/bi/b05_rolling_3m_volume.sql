-- Q: What is the 3-month moving average of Seoul apartment trade volume?
-- Skills: window frame (ROWS BETWEEN ... PRECEDING AND CURRENT ROW).
-- The first two months have fewer than 3 months in the window: see months_in_window.
with monthly as (
    select dt.month_start, dt.year_month, count(*) as trades
    from {{ ref('fct_apartment_trades') }} as f
    join {{ ref('dim_trade_status') }} as s on f.trade_status_key = s.trade_status_key
    join {{ ref('dim_date') }} as dt on f.contract_date = dt.date_day
    where not s.is_cancelled
    group by dt.month_start, dt.year_month
)

select
    year_month,
    trades,
    round(avg(trades) over (order by month_start rows between 2 preceding and current row)) as trades_3m_avg,
    count(*) over (order by month_start rows between 2 preceding and current row) as months_in_window
from monthly
order by month_start