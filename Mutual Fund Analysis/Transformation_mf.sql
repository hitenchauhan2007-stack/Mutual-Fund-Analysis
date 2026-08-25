-- Query 1: Fund Performance Ranking (within each category)
SELECT 
    f.amfi_code,
    f.scheme_name,
    f.fund_house,
    f.category,
    f.sub_category,
    fp.return_1yr_pct,
    fp.return_3yr_pct,
    fp.return_5yr_pct,
    fp.benchmark_3yr_pct,
    fp.alpha,
    fp.sharpe_ratio,
    fp.aum_crore,
    fp.expense_ratio_pct,
    fp.morningstar_rating,
    RANK() OVER (PARTITION BY f.sub_category ORDER BY fp.return_3yr_pct DESC) AS rank_in_category
FROM dim_fund f
JOIN fact_scheme_performance fp ON f.amfi_code = fp.amfi_code
ORDER BY f.category, rank_in_category;


-- Query 2: NAV Trend with Daily % Change (Last 252 trading days)
WITH ranked_nav AS (
    SELECT 
        f.amfi_code,
        f.scheme_name,
        f.fund_house,
        f.category,
        n.nav_date,
        n.nav,
        LAG(n.nav) OVER (PARTITION BY f.amfi_code ORDER BY n.nav_date) AS prev_nav,
        ROW_NUMBER() OVER ( PARTITION BY f.amfi_code ORDER BY n.nav_date DESC ) AS rn
    FROM dim_fund f
    JOIN fact_nav n ON f.amfi_code = n.amfi_code)
SELECT
    amfi_code,
    scheme_name,
    fund_house,
    category,
    nav_date,
    nav,
    prev_nav,
    ROUND(((nav - prev_nav) / prev_nav) * 100, 2 ) AS nav_change_pct
FROM ranked_nav
WHERE rn <= 252
ORDER BY amfi_code, nav_date DESC;


-- Query 3: Investor Demographics by Fund, State, City Tier, Age Group
SELECT 
    f.amfi_code,
    f.scheme_name,
    f.category,
    t.state,
    t.city_tier,
    t.age_group,
    COUNT(DISTINCT t.investor_id) AS investor_count,
    COUNT(t.transaction_id) AS transaction_count,
    SUM(t.amount_inr) AS total_investment_inr,
    AVG(t.amount_inr)::INT AS avg_transaction_inr,
    ROUND(SUM(t.amount_inr) / 10000000.0, 2) AS total_investment_crore
FROM dim_fund f
JOIN fact_investor_transactions t ON f.amfi_code = t.amfi_code
GROUP BY f.amfi_code, f.scheme_name, f.category, t.state, t.city_tier, t.age_group
ORDER BY f.category, total_investment_inr DESC;


-- Query 4: Category-Level Inflows with 12M Rolling Avg & MoM Growth
SELECT 
    c.month_date,
    c.category,
    c.net_inflow_crore,
    SUM(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date 
        ROWS BETWEEN 11 PRECEDING AND CURRENT ROW) AS inflow_12m_rolling,
    LAG(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date) AS prev_month_inflow,
    ROUND(((c.net_inflow_crore - LAG(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date)) 
            / LAG(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date) * 100), 2) AS mom_growth_pct
FROM fact_category_inflows c
ORDER BY c.category, c.month_date DESC;


-- Query 5: Fund Portfolio Composition by Sector
SELECT 
    f.amfi_code,
    f.scheme_name,
    f.category,
    ph.sector,
    COUNT(ph.stock_symbol) AS stock_count,
    SUM(ph.weight_pct) AS sector_weight_pct,
    SUM(ph.market_value_cr) AS sector_market_value_cr,
    ROUND(AVG(ph.weight_pct), 2) AS avg_stock_weight_pct
FROM dim_fund f
JOIN fact_portfolio_holdings ph ON f.amfi_code = ph.amfi_code
GROUP BY f.amfi_code, f.scheme_name, f.category, ph.sector
ORDER BY f.amfi_code, sector_weight_pct DESC;

-- Query 6: Top 10 Funds by 3-Year Return (All Categories)
SELECT 
    f.scheme_name,
    f.fund_house,
    f.category,
    fp.return_1yr_pct,
    fp.return_3yr_pct,
    fp.return_5yr_pct,
    fp.alpha,
    fp.sharpe_ratio,
    fp.aum_crore,
    RANK() OVER (ORDER BY fp.return_3yr_pct DESC) AS rank_all_funds
FROM dim_fund f
JOIN fact_scheme_performance fp ON f.amfi_code = fp.amfi_code
WHERE fp.return_3yr_pct IS NOT NULL
ORDER BY fp.return_3yr_pct DESC
LIMIT 10;


-- Query 7: Monthly SIP Inflows & Growth Metrics
SELECT 
    month_date,
    sip_inflow_crore,
    active_sip_accounts_crore,
    sip_aum_lakh_crore,
    yoy_growth_pct,
    LAG(sip_inflow_crore) OVER (ORDER BY month_date) AS prev_month_inflow,
    ROUND(((sip_inflow_crore - LAG(sip_inflow_crore) OVER (ORDER BY month_date)) 
            / LAG(sip_inflow_crore) OVER (ORDER BY month_date) * 100), 2) AS mom_sip_growth_pct
FROM fact_sip_inflows_monthly
ORDER BY month_date DESC;


-- Query 8: Fund House AUM Over Time with QoQ Growth
SELECT 
    aum_date,
    fund_house,
    aum_crore,
    aum_lakh_crore,
    num_schemes,
    LAG(aum_crore) OVER (PARTITION BY fund_house ORDER BY aum_date) AS prev_period_aum,
    ROUND(((aum_crore - LAG(aum_crore) OVER (PARTITION BY fund_house ORDER BY aum_date)) 
            / LAG(aum_crore) OVER (PARTITION BY fund_house ORDER BY aum_date) * 100), 2) AS qoq_aum_growth_pct
FROM fact_aum_by_fundhouse
ORDER BY fund_house, aum_date DESC;



-- CREATE VIEWS
-- ============================================================

-- View 1: Fund Performance Ranking
CREATE OR REPLACE VIEW vw_fund_performance_ranking AS
SELECT 
    f.amfi_code,
    f.scheme_name,
    f.fund_house,
    f.category,
    f.sub_category,
    fp.return_1yr_pct,
    fp.return_3yr_pct,
    fp.return_5yr_pct,
    fp.benchmark_3yr_pct,
    fp.alpha,
    fp.sharpe_ratio,
    fp.aum_crore,
    fp.expense_ratio_pct,
    fp.morningstar_rating,
    RANK() OVER (PARTITION BY f.sub_category ORDER BY fp.return_3yr_pct DESC) AS rank_in_category
FROM dim_fund f
JOIN fact_scheme_performance fp ON f.amfi_code = fp.amfi_code
ORDER BY f.category, rank_in_category;

-- View 2: NAV Trend with Daily % Change
CREATE OR REPLACE VIEW vw_nav_trends AS
WITH ranked_nav AS (
    SELECT 
        f.amfi_code,
        f.scheme_name,
        f.fund_house,
        f.category,
        n.nav_date,
        n.nav,
        LAG(n.nav) OVER (PARTITION BY f.amfi_code ORDER BY n.nav_date) AS prev_nav,
        ROW_NUMBER() OVER (PARTITION BY f.amfi_code ORDER BY n.nav_date DESC) AS rn
    FROM dim_fund f
    JOIN fact_nav n ON f.amfi_code = n.amfi_code
)
SELECT
    amfi_code,
    scheme_name,
    fund_house,
    category,
    nav_date,
    nav,
    prev_nav,
    ROUND(((nav - prev_nav) / prev_nav) * 100, 2) AS nav_change_pct
FROM ranked_nav
WHERE rn <= 252
ORDER BY amfi_code, nav_date DESC;

-- View 3: Investor Demographics
CREATE OR REPLACE VIEW vw_investor_demographics AS
SELECT 
    f.amfi_code,
    f.scheme_name,
    f.category,
    t.state,
    t.city_tier,
    t.age_group,
    COUNT(DISTINCT t.investor_id) AS investor_count,
    COUNT(t.transaction_id) AS transaction_count,
    SUM(t.amount_inr) AS total_investment_inr,
    AVG(t.amount_inr)::INT AS avg_transaction_inr,
    ROUND(SUM(t.amount_inr) / 10000000.0, 2) AS total_investment_crore
FROM dim_fund f
JOIN fact_investor_transactions t ON f.amfi_code = t.amfi_code
GROUP BY f.amfi_code, f.scheme_name, f.category, t.state, t.city_tier, t.age_group
ORDER BY f.category, total_investment_inr DESC;

-- View 4: Category Inflows with 12M Rolling & MoM Growth
CREATE OR REPLACE VIEW vw_category_inflows AS
SELECT 
    c.month_date,
    c.category,
    c.net_inflow_crore,
    SUM(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date 
        ROWS BETWEEN 11 PRECEDING AND CURRENT ROW) AS inflow_12m_rolling,
    LAG(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date) AS prev_month_inflow,
    ROUND(((c.net_inflow_crore - LAG(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date)) 
            / LAG(c.net_inflow_crore) OVER (PARTITION BY c.category ORDER BY c.month_date) * 100), 2) AS mom_growth_pct
FROM fact_category_inflows c
ORDER BY c.category, c.month_date DESC;

-- View 5: Portfolio Holdings by Sector
CREATE OR REPLACE VIEW vw_portfolio_holdings AS
SELECT 
    f.amfi_code,
    f.scheme_name,
    f.category,
    ph.sector,
    COUNT(ph.stock_symbol) AS stock_count,
    SUM(ph.weight_pct) AS sector_weight_pct,
    SUM(ph.market_value_cr) AS sector_market_value_cr,
    ROUND(AVG(ph.weight_pct), 2) AS avg_stock_weight_pct
FROM dim_fund f
JOIN fact_portfolio_holdings ph ON f.amfi_code = ph.amfi_code
GROUP BY f.amfi_code, f.scheme_name, f.category, ph.sector
ORDER BY f.amfi_code, sector_weight_pct DESC;

-- View 6: Top 10 Performers by 3-Year Return
CREATE OR REPLACE VIEW vw_top_performers AS
SELECT 
    f.scheme_name,
    f.fund_house,
    f.category,
    fp.return_1yr_pct,
    fp.return_3yr_pct,
    fp.return_5yr_pct,
    fp.alpha,
    fp.sharpe_ratio,
    fp.aum_crore,
    RANK() OVER (ORDER BY fp.return_3yr_pct DESC) AS rank_all_funds
FROM dim_fund f
JOIN fact_scheme_performance fp ON f.amfi_code = fp.amfi_code
WHERE fp.return_3yr_pct IS NOT NULL
ORDER BY fp.return_3yr_pct DESC
LIMIT 10;

-- View 7: SIP Trends with MoM Growth
CREATE OR REPLACE VIEW vw_sip_trends AS
SELECT 
    month_date,
    sip_inflow_crore,
    active_sip_accounts_crore,
    sip_aum_lakh_crore,
    yoy_growth_pct,
    LAG(sip_inflow_crore) OVER (ORDER BY month_date DESC) AS prev_month_inflow,
    ROUND(((CAST(sip_inflow_crore AS NUMERIC) - CAST(LAG(sip_inflow_crore) OVER (ORDER BY month_date DESC) AS NUMERIC)) 
            / CAST(LAG(sip_inflow_crore) OVER (ORDER BY month_date DESC) AS NUMERIC) * 100), 2) AS mom_sip_growth_pct
FROM fact_sip_inflows_monthly
ORDER BY month_date DESC;

-- View 8: Fund House AUM Trends with QoQ Growth
CREATE OR REPLACE VIEW vw_fundhouse_aum AS
SELECT 
    aum_date,
    fund_house,
    aum_crore,
    aum_lakh_crore,
    num_schemes,
    LAG(aum_crore) OVER (PARTITION BY fund_house ORDER BY aum_date) AS prev_period_aum,
    ROUND(((aum_crore - LAG(aum_crore) OVER (PARTITION BY fund_house ORDER BY aum_date)) 
            / LAG(aum_crore) OVER (PARTITION BY fund_house ORDER BY aum_date) * 100), 2) AS qoq_aum_growth_pct
FROM fact_aum_by_fundhouse
ORDER BY fund_house, aum_date DESC;