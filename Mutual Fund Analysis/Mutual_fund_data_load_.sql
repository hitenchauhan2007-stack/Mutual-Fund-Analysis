-- Creating Tables
-- ============================================================
-- DIMENSION TABLES
-- ============================================================

CREATE TABLE dim_fund (
    amfi_code INT PRIMARY KEY,
    fund_house VARCHAR(100) NOT NULL,
    scheme_name VARCHAR(200) NOT NULL,
    category VARCHAR(50),
    sub_category VARCHAR(50),
    plan VARCHAR(50),
    launch_date DATE,
    benchmark VARCHAR(100),
    expense_ratio_pct DECIMAL(5, 2),
    exit_load_pct DECIMAL(5, 2),
    min_sip_amount INT,
    min_lumpsum_amount INT,
    fund_manager VARCHAR(100),
    risk_category VARCHAR(50),
    sebi_category_code VARCHAR(10),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE dim_benchmark (
    index_id SERIAL PRIMARY KEY,
    date DATE NOT NULL,
    index_name VARCHAR(100) NOT NULL,
    close_value DECIMAL(12, 2),
    UNIQUE(date, index_name)
);

-- ============================================================
-- FACT TABLES
-- ============================================================

CREATE TABLE fact_nav (
    nav_id SERIAL PRIMARY KEY,
    amfi_code INT NOT NULL,
    nav_date DATE NOT NULL,
    nav DECIMAL(10, 4),
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code),
    UNIQUE(amfi_code, nav_date)
);

CREATE INDEX idx_fact_nav_date ON fact_nav(nav_date);
CREATE INDEX idx_fact_nav_amfi ON fact_nav(amfi_code);

CREATE TABLE fact_aum_by_fundhouse (
    aum_id SERIAL PRIMARY KEY,
    aum_date DATE NOT NULL,
    fund_house VARCHAR(100) NOT NULL,
    aum_lakh_crore DECIMAL(10, 2),
    aum_crore BIGINT,
    num_schemes INT,
    UNIQUE(aum_date, fund_house)
);

CREATE INDEX idx_fact_aum_date ON fact_aum_by_fundhouse(aum_date);
CREATE INDEX idx_fact_aum_fundhouse ON fact_aum_by_fundhouse(fund_house);

CREATE TABLE fact_sip_inflows_monthly (
    sip_id SERIAL PRIMARY KEY,
    month_date DATE NOT NULL UNIQUE,
    sip_inflow_crore BIGINT,
    active_sip_accounts_crore DECIMAL(10, 2),
    new_sip_accounts_lakh DECIMAL(10, 2),
    sip_aum_lakh_crore DECIMAL(10, 2),
    yoy_growth_pct DECIMAL(5, 2)
);

CREATE TABLE fact_category_inflows (
    category_inflow_id SERIAL PRIMARY KEY,
    month_date DATE NOT NULL,
    category VARCHAR(50) NOT NULL,
    net_inflow_crore DECIMAL(15, 2),
    UNIQUE(month_date, category)
);

CREATE INDEX idx_fact_category_inflows_month ON fact_category_inflows(month_date);
CREATE INDEX idx_fact_category_inflows_category ON fact_category_inflows(category);

CREATE TABLE fact_folio_count_monthly (
    folio_id SERIAL PRIMARY KEY,
    month_date DATE NOT NULL UNIQUE,
    total_folios_crore DECIMAL(10, 2),
    equity_folios_crore DECIMAL(10, 2),
    debt_folios_crore DECIMAL(10, 2),
    hybrid_folios_crore DECIMAL(10, 2),
    others_folios_crore DECIMAL(10, 2)
);

CREATE TABLE fact_scheme_performance (
    performance_id SERIAL PRIMARY KEY,
    amfi_code INT NOT NULL UNIQUE,
    scheme_name VARCHAR(200),
    fund_house VARCHAR(100),
    category VARCHAR(50),
    plan VARCHAR(50),
    return_1yr_pct DECIMAL(8, 2),
    return_3yr_pct DECIMAL(8, 2),
    return_5yr_pct DECIMAL(8, 2),
    benchmark_3yr_pct DECIMAL(8, 2),
    alpha DECIMAL(8, 2),
    beta DECIMAL(8, 2),
    sharpe_ratio DECIMAL(8, 2),
    sortino_ratio DECIMAL(8, 2),
    std_dev_ann_pct DECIMAL(8, 2),
    max_drawdown_pct DECIMAL(8, 2),
    aum_crore BIGINT,
    expense_ratio_pct DECIMAL(5, 2),
    morningstar_rating INT,
    risk_grade VARCHAR(50),
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code)
);

CREATE TABLE fact_investor_transactions (
    transaction_id SERIAL PRIMARY KEY,
    investor_id VARCHAR(50) NOT NULL,
    transaction_date DATE NOT NULL,
    amfi_code INT NOT NULL,
    transaction_type VARCHAR(50),
    amount_inr BIGINT,
    state VARCHAR(50),
    city VARCHAR(50),
    city_tier VARCHAR(10),
    age_group VARCHAR(20),
    gender VARCHAR(10),
    annual_income_lakh DECIMAL(10, 2),
    payment_mode VARCHAR(50),
    kyc_status VARCHAR(20),
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code)
);

CREATE INDEX idx_fact_txn_date ON fact_investor_transactions(transaction_date);
CREATE INDEX idx_fact_txn_amfi ON fact_investor_transactions(amfi_code);
CREATE INDEX idx_fact_txn_investor ON fact_investor_transactions(investor_id);
CREATE INDEX idx_fact_txn_state ON fact_investor_transactions(state);

CREATE TABLE fact_portfolio_holdings (
    holding_id SERIAL PRIMARY KEY,
    amfi_code INT NOT NULL,
    stock_symbol VARCHAR(20),
    stock_name VARCHAR(150),
    sector VARCHAR(50),
    weight_pct DECIMAL(8, 2),
    market_value_cr DECIMAL(15, 2),
    current_price_inr DECIMAL(10, 2),
    portfolio_date DATE,
    FOREIGN KEY (amfi_code) REFERENCES dim_fund(amfi_code)
);

CREATE INDEX idx_fact_holdings_amfi ON fact_portfolio_holdings(amfi_code);
CREATE INDEX idx_fact_holdings_date ON fact_portfolio_holdings(portfolio_date);
CREATE INDEX idx_fact_holdings_sector ON fact_portfolio_holdings(sector);

--ALterations

ALTER TABLE fact_sip_inflows_monthly
ALTER COLUMN month_date TYPE VARCHAR(15);

ALTER TABLE fact_category_inflows
ALTER COLUMN month_date TYPE VARCHAR(15);

ALTER TABLE fact_folio_count_monthly
ALTER COLUMN month_date TYPE VARCHAR(15);


--Loading Data

-- Load dim_fund
COPY dim_fund (amfi_code, fund_house, scheme_name, category, sub_category, plan, launch_date, benchmark, expense_ratio_pct, exit_load_pct, min_sip_amount, min_lumpsum_amount, fund_manager, risk_category, sebi_category_code) 
FROM 'C:\CSV_data\01_fund_master.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load fact_nav
COPY fact_nav (amfi_code, nav_date, nav) 
FROM 'C:\CSV_data\02_nav_history.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load fact_aum_by_fundhouse
COPY fact_aum_by_fundhouse (aum_date, fund_house, aum_lakh_crore, aum_crore, num_schemes) 
FROM 'C:\CSV_data\03_aum_by_fund_house.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load fact_sip_inflows_monthly
COPY fact_sip_inflows_monthly (month_date, sip_inflow_crore, active_sip_accounts_crore, new_sip_accounts_lakh, sip_aum_lakh_crore, yoy_growth_pct) 
FROM 'C:\CSV_data\04_monthly_sip_inflows.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',', NULL '');

-- Load fact_category_inflows
COPY fact_category_inflows (month_date, category, net_inflow_crore) 
FROM 'C:\CSV_data\05_category_inflows.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load fact_folio_count_monthly
COPY fact_folio_count_monthly (month_date, total_folios_crore, equity_folios_crore, debt_folios_crore, hybrid_folios_crore, others_folios_crore) 
FROM 'C:\CSV_data\06_industry_folio_count.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load fact_scheme_performance
COPY fact_scheme_performance (amfi_code, scheme_name, fund_house, category, plan, return_1yr_pct, return_3yr_pct, return_5yr_pct, benchmark_3yr_pct, alpha, beta, sharpe_ratio, sortino_ratio, std_dev_ann_pct, max_drawdown_pct, aum_crore, expense_ratio_pct, morningstar_rating, risk_grade) 
FROM 'C:\CSV_data\07_scheme_performance.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load fact_investor_transactions
COPY fact_investor_transactions (investor_id, transaction_date, amfi_code, transaction_type, amount_inr, state, city, city_tier, age_group, gender, annual_income_lakh, payment_mode, kyc_status) 
FROM 'C:\CSV_data\08_investor_transactions.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load fact_portfolio_holdings
COPY fact_portfolio_holdings (amfi_code, stock_symbol, stock_name, sector, weight_pct, market_value_cr, current_price_inr, portfolio_date) 
FROM 'C:\CSV_data\09_portfolio_holdings.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Load dim_benchmark
COPY dim_benchmark (date, index_name, close_value) 
FROM 'C:\CSV_data\10_benchmark_indices.csv' 
WITH (FORMAT csv, HEADER true, DELIMITER ',');
--Data loading finished

