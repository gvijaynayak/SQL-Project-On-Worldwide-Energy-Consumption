CREATE DATABASE ENERGYDB2;
USE ENERGYDB2;

-- 1. country table
CREATE TABLE country (
    CID VARCHAR(10) PRIMARY KEY,
    Country VARCHAR(100) UNIQUE
);

SELECT * FROM COUNTRY;

-- 2. emission_3 table
CREATE TABLE emission_3 (
    country VARCHAR(100),
        energy_type VARCHAR(50),
    year INT,
    emission INT,
    per_capita_emission DOUBLE,
    FOREIGN KEY (country) REFERENCES country(Country)
);

SELECT * FROM EMISSION_3;


-- 3. population table
CREATE TABLE population (
    countries VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (countries) REFERENCES country(Country)
);

SELECT * FROM POPULATION;

-- 4. production table
CREATE TABLE production (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    production INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);


SELECT * FROM PRODUCTION;

-- 5. gdp_3 table
CREATE TABLE gdp_3 (
    Country VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (Country) REFERENCES country(Country)
);

SELECT * FROM GDP_3;

-- 6. consumption table
CREATE TABLE consumption (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    consumption INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);

SELECT * FROM CONSUMPTION;


-- General & Comparative Analysis

-- 1.What is the total emission per country for the most recent year available?

SELECT country, SUM(emission) AS total_emission
FROM emission_3
WHERE year = (
    SELECT MAX(year)
    FROM emission_3
)
GROUP BY country;



-- 2.What are the top 5 countries by GDP in the most recent year?

SELECT Country, Value AS GDP
FROM gdp_3
WHERE year = (
    SELECT MAX(year) 
    FROM gdp_3
)
ORDER BY Value DESC
LIMIT 5;


-- 3. Compare energy production and consumption by country and year.

SELECT p.country, p.year, p.energy, p.production, c.consumption,
    (p.production - c.consumption) AS energy_balance
FROM production p
JOIN consumption c
    ON p.country = c.country AND p.year = c.year AND p.energy = c.energy
ORDER BY p.country, p.year;


-- 4. Which energy types contribute most to emissions across all countries?

SELECT energy_type, SUM(emission) AS total_emissions
FROM emission_3
GROUP BY energy_type
ORDER BY total_emissions DESC
LIMIT 1;


-- Trend Analysis Over Time

-- 5.How have global emissions changed year over year?

SELECT year, SUM(emission) AS total_global_emissions
FROM emission_3
GROUP BY year
ORDER BY year;


-- 6.What is the trend in GDP for each country over the given years?

SELECT
    Country, year, Value AS GDP
FROM gdp_3
ORDER BY Country, year;

SELECT Country, year, Value AS GDP,
    Value - LAG(Value) OVER (PARTITION BY Country ORDER BY year) AS yoy_gdp_change
FROM gdp_3
ORDER BY Country, year;


-- 7.How has population growth affected total emissions in each country?

SELECT e.country, e.year, p.Value AS population,
    SUM(e.emission) AS total_emissions
FROM emission_3 e
JOIN population p ON e.country = p.countries AND e.year = p.year
GROUP BY e.country, e.year, p.Value
ORDER BY e.country, e.year;


-- 8. Has energy consumption increased or decreased over the years for major economies?
-- Step 1: Get top 5 economies by GDP for latest year
WITH top5 AS (
    SELECT Country
    FROM gdp_3
    WHERE year = (SELECT MAX(year) FROM gdp_3)
    ORDER BY Value DESC
    LIMIT 5
)
-- Step 2: Calculate yearly consumption for these countries
SELECT c.country,
       c.year,
       SUM(c.consumption) AS total_consumption
FROM consumption c
JOIN top5 t ON c.country = t.Country
GROUP BY c.country, c.year
ORDER BY c.country, c.year;




-- 9. What is the average yearly change in emissions per capita for each country?
SELECT 
    country,
    ROUND(AVG(yearly_change), 4) AS avg_yearly_change_per_capita
FROM (
    SELECT 
        country,
        year,
        per_capita_emission,
        per_capita_emission 
        - LAG(per_capita_emission) 
          OVER (PARTITION BY country ORDER BY year) AS yearly_change
    FROM emission_3
) t
WHERE yearly_change IS NOT NULL   -- removes first year (no previous value)
GROUP BY country
ORDER BY country;


-- Ratio & Per Capita Analysis

-- 10. What is the emission-to-GDP ratio for each country by year?

SELECT e.country, e.year,
    SUM(e.emission) / g.Value AS emission_to_gdp_ratio
FROM emission_3 e
JOIN gdp_3 g ON e.country = g.Country AND e.year = g.year
GROUP BY e.country, e.year, g.Value
ORDER BY e.country, e.year;



-- 11.What is the energy consumption per capita for each country over the last decade?

SELECT
    c.country,
    c.year,
    ROUND(SUM(c.consumption) / p.Value, 6) AS consumption_per_capita
FROM consumption c
JOIN population p
  ON c.country = p.countries
 AND c.year = p.year
WHERE c.year >= (
    SELECT MAX(year) - 10 FROM consumption
)
GROUP BY c.country, c.year, p.Value
ORDER BY c.country, c.year;



-- 12. How does energy production per capita vary across countries?

SELECT
    pr.country,
    pr.year,
    ROUND(SUM(pr.production) / p.Value, 6) AS production_per_capita
FROM production pr
JOIN population p
  ON pr.country = p.countries
 AND pr.year = p.year
GROUP BY pr.country, pr.year, p.Value
ORDER BY pr.country, pr.year;


-- 13. Which countries have the highest energy consumption relative to GDP?

SELECT
    c.country,
    ROUND(SUM(c.consumption) / g.Value, 6) AS consumption_gdp_ratio
FROM consumption c
JOIN gdp_3 g
  ON c.country = g.Country
 AND c.year = g.year
WHERE c.year = (SELECT MAX(year) FROM consumption)
GROUP BY c.country, g.Value
ORDER BY consumption_gdp_ratio DESC
LIMIT 10;


-- 14. What is the correlation between GDP growth and energy production growth?
-- Step 1: Aggregate total production per country-year
WITH prod_agg AS (
    SELECT country, year, SUM(production) AS total_production
    FROM production
    GROUP BY country, year
),
gdp_growth AS (
    SELECT Country, year, Value AS GDP,
           Value - LAG(Value) OVER (PARTITION BY Country ORDER BY year) AS gdp_growth
    FROM gdp_3
),
prod_growth AS (
    SELECT country, year, total_production,
           total_production - LAG(total_production) OVER (PARTITION BY country ORDER BY year) AS production_growth
    FROM prod_agg
)
-- Step 2: Join GDP and production growth
SELECT g.Country,
       g.year,
       g.GDP,
       g.gdp_growth,
       p.total_production,
       p.production_growth
FROM gdp_growth g
JOIN prod_growth p
  ON g.Country = p.country AND g.year = p.year
ORDER BY g.Country, g.year;




--   Global Comparisons

-- 15.What are the top 10 countries by population and how do their emissions compare?

SELECT
    p.countries AS country,
    p.Value AS population,
    SUM(e.emission) AS total_emissions
FROM population p
JOIN emission_3 e
  ON p.countries = e.country
 AND p.year = e.year
WHERE p.year = (SELECT MAX(year)-1 FROM population)
GROUP BY p.countries,p.Value
ORDER BY population DESC
LIMIT 10;


-- 16. Which countries have improved (reduced) their per capita emissions the most over the last decade?

WITH latest AS (
    SELECT country, per_capita_emission
    FROM emission_3
    WHERE year = 2023
),
past AS (
    SELECT country, per_capita_emission
    FROM emission_3
    WHERE year = 2022
)
SELECT 
    l.country,
    ROUND(p.per_capita_emission - l.per_capita_emission, 6) AS reduction_per_capita
FROM latest l
JOIN past p ON l.country = p.country
ORDER BY reduction_per_capita DESC
LIMIT 10;


-- 17. What is the global share (%) of emissions by country?
SELECT
    e.country,
    SUM(e.emission) AS total_emissions,
    ROUND( (SUM(e.emission) / 
            (SELECT SUM(emission) 
             FROM emission_3 
             WHERE year = (SELECT MAX(year) FROM emission_3))
           ) * 100, 2) AS share_percent
FROM emission_3 e
WHERE e.year = (SELECT MAX(year) FROM emission_3)
GROUP BY e.country
ORDER BY share_percent DESC;


-- 18. What is the global average GDP, emission, and population by year?

SELECT
    g.year,
    ROUND(AVG(g.Value), 2) AS avg_gdp,
    ROUND(AVG(e.emission), 2) AS avg_emission,
    ROUND(AVG(p.Value), 2) AS avg_population
FROM gdp_3 g
JOIN emission_3 e
  ON g.Country = e.country AND g.year = e.year
JOIN population p
  ON g.Country = p.countries AND g.year = p.year
GROUP BY g.year
ORDER BY g.year;


