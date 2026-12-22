-- Cross-database helpers for the BI star schema (DuckDB dev / BigQuery prod).

-- One row per calendar day between start_date and end_date (inclusive).
{% macro date_spine_days(start_date, end_date) %}
  {% if target.type == 'bigquery' %}
    select date_day
    from unnest(generate_date_array(date '{{ start_date }}', date '{{ end_date }}')) as date_day
  {% else %}
    select cast(d as date) as date_day
    from (
      select unnest(generate_series(date '{{ start_date }}', date '{{ end_date }}', interval 1 day)) as d
    )
  {% endif %}
{% endmacro %}

-- ISO day of week: 1 = Monday ... 7 = Sunday.
{% macro iso_day_of_week(col) %}
  {% if target.type == 'bigquery' %}
    mod(extract(dayofweek from {{ col }}) + 5, 7) + 1
  {% else %}
    isodow({{ col }})
  {% endif %}
{% endmacro %}

-- Readable composite key for the trade status junk dimension, e.g. C0-P0-D1-matched.
-- Returns NULL if any input is NULL, so not_null tests catch bad inputs.
{% macro trade_status_key(cancelled, presale, direct, status) %}
  'C' || case when {{ cancelled }} then '1' when not {{ cancelled }} then '0' end
  || '-P' || case when {{ presale }} then '1' when not {{ presale }} then '0' end
  || '-D' || case when {{ direct }} then '1' when not {{ direct }} then '0' end
  || '-' || {{ status }}
{% endmacro %}
-- First day of the month for a date expression.
{% macro month_start(col) %}
  {% if target.type == 'bigquery' %}
    date_trunc({{ col }}, month)
  {% else %}
    cast(date_trunc('month', {{ col }}) as date)
  {% endif %}
{% endmacro %}

-- Date minus n days, returned as DATE.
{% macro date_minus_days(col, n) %}
  {% if target.type == 'bigquery' %}
    date_sub({{ col }}, interval {{ n }} day)
  {% else %}
    cast({{ col }} - interval {{ n }} day as date)
  {% endif %}
{% endmacro %}

-- Median. DuckDB is exact; BigQuery has no exact aggregate median,
-- so approx_quantiles is used (may differ very slightly from DuckDB).
{% macro median(col) %}
  {% if target.type == 'bigquery' %}
    approx_quantiles({{ col }}, 100)[offset(50)]
  {% else %}
    median({{ col }})
  {% endif %}
{% endmacro %}          