/*===========================================
			         Change-Over-Time
=============================================
>> Analyze how measure evolves over time.
>> Hepls track trends and identify seasonality in your data.*/

-- Analyze Sales Performance Over Time:
-- BY YEARS
SELECT
	YEAR(order_date) AS order_year,
	SUM(sales_amount) AS total_sales,
	COUNT(DISTINCT customer_key) total_customers,
	SUM(quantity) AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date)
ORDER BY order_year


-- BY MONTHS
SELECT
	MONTH(order_date) AS order_month,
	SUM(sales_amount) AS total_sales,
	COUNT(DISTINCT customer_key) total_customers,
	SUM(quantity) AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY MONTH(order_date)
ORDER BY order_month


-- BY YEARS & MONTHS
SELECT
	YEAR(order_date) AS order_year,
	MONTH(order_date) AS order_month,
	SUM(sales_amount) AS total_sales,
	COUNT(DISTINCT customer_key) total_customers,
	SUM(quantity) AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date), MONTH(order_date)
ORDER BY order_year, order_month
----------OR
SELECT
	DATETRUNC(MONTH, order_date) AS order_date,
	SUM(sales_amount) AS total_sales,
	COUNT(DISTINCT customer_key) AS total_customers,
	SUM(quantity) AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH, order_date)
ORDER BY DATETRUNC(MONTH, order_date)
------OR
SELECT
	FORMAT(order_date, 'yyyy-MMM') AS order_date,
	SUM(sales_amount) AS total_sales,
	COUNT(customer_key) AS total_customers,
	SUM(quantity) AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY FORMAT(order_date, 'yyyy-MMM')
ORDER BY FORMAT(order_date, 'yyyy-MMM') -- the output of format is string so the result is not gonna be sorted

-------------------------------------------------------------------------------------

/*===========================================
			      CUMULATIVE ANALYSIS
=============================================
>> Aggregate the data progressively over time. (Running Total)
>> Helps to understand whether our business is growing or declining.*/

-- Calculate the total sales per year and the running total of sales over time
SELECT
	YEAR(order_date) AS order_year,
	SUM(sales_amount) AS total_sales,
	SUM(SUM(sales_amount)) OVER (ORDER BY YEAR(order_date)) year_running_total
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date)
ORDER BY YEAR(order_date)


-- Calculate the total sales per month and the running total of sales over time
SELECT
	MONTH(order_date) AS order_month,
	SUM(sales_amount)AS total_sales,
	SUM(SUM(sales_amount)) OVER (ORDER BY MONTH(order_date)) AS month_running_total
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY MONTH(order_date)
ORDER BY order_month


-- Calculate the total sales per year & month and the running total of sales over time
SELECT
	DATETRUNC(MONTH, order_date) AS order_date,
	SUM(sales_amount)AS total_sales,
	SUM(SUM(sales_amount)) OVER (ORDER BY DATETRUNC(MONTH, order_date)) AS month_running_total
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(MONTH, order_date)
ORDER BY DATETRUNC(MONTH, order_date)


-- Calculate the total sales per year & month and the running total "FOR EACH YEAR"of sales over time  
SELECT 
	order_date,
	total_sales,
	SUM(total_sales) OVER (PARTITION BY YEAR(order_date) ORDER BY order_date) AS running_total_sales
FROM (
SELECT
	DATETRUNC(MONTH, order_date) AS order_date,
	SUM(sales_amount) AS total_sales
FROM gold.fact_sales
WHERE order_date IS NOT NULL 
GROUP BY DATETRUNC(MONTH, order_date)
)T
ORDER BY order_date


-- Calculate the total sales per year and the running total of sales over time
-- &
-- Calculate the average price per year and the moving average over time
SELECT
	YEAR(order_date) order_year,
	SUM(sales_amount) AS total_sales,
	SUM(SUM(sales_amount)) OVER (ORDER BY YEAR(order_date)) AS running_total_sales,
	SUM(AVG(price)) OVER (ORDER BY YEAR(order_date)) AS moving_avg_price
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date)
ORDER BY order_year

-------------------------------------------------------------------------------------
  
/*===========================================
			      PERFORMANCE ANALYSIS
=============================================
>> Comparing the current value to a target value.
>> Helps measure success and compare performance.*/

/* Write an SQL query to display each product's yearly sales, its average yearly sales, and the difference from the average. 
Also, compare each year's sales with the previous year's sales and show whether sales increased, decreased, or stayed the same.*/
WITH yearly_product_sales AS (
SELECT
	p.product_name,
	YEAR(order_date) order_year,
	SUM(sales_amount) current_sales
FROM gold.fact_sales s
INNER JOIN gold.dim_products p
ON s.product_key = p.product_key
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date), p.product_name
)
SELECT
	order_year,
	product_name,
	current_sales,
	AVG(current_sales) OVER (PARTITION BY product_name) avg_sales,
	current_sales - AVG(current_sales) OVER (PARTITION BY product_name) AS diff_avg,
	CASE WHEN current_sales - AVG(current_sales) OVER (PARTITION BY product_name) > 0 THEN 'Above Avg'
		 WHEN current_sales - AVG(current_sales) OVER (PARTITION BY product_name) < 0 THEN 'Below Avg'
		 ELSE 'Avg'
	END AS avg_change,
	LAG(current_sales) OVER (PARTITION BY product_name ORDER BY order_year) AS py_sales,
	current_sales - LAG(current_sales) OVER (PARTITION BY product_name ORDER BY order_year) AS diff_py,
	CASE WHEN current_sales - LAG(current_sales) OVER (PARTITION BY product_name ORDER BY order_year) > 0 THEN 'Increase'
		 WHEN current_sales - LAG(current_sales) OVER (PARTITION BY product_name ORDER BY order_year) < 0 THEN 'Decrease'
		 ELSE 'No Change'
	END AS py_change
FROM yearly_product_sales
ORDER BY product_name, order_year

-------------------------------------------------------------------------------------
  
/*===========================================
			         Part--to--Whole
				        Proportional
=============================================
>> Analyze how an individual part is performing compared to the overall.
>> Allowing us to understand which category has the greatest impact on the business.
> ex: ([Measure] / Total[Measure] * 100 BY [Dimension])
> ex: (sales / total_sales) * 100 BY Category */

-- Which category contribute the most to overall sales?
WITH category_sales AS(
SELECT
	category,
	SUM(sales_amount) AS total_sales
FROM gold.fact_sales s
INNER JOIN gold.dim_products p
ON s.product_key = p.product_key
GROUP BY p.category
)
SELECT
	category,
	total_sales,
	SUM(total_sales) OVER() overall_sales,
	CONCAT(ROUND(CAST(total_sales AS FLOAT) / SUM(total_sales) OVER() * 100, 2), '%') AS percentage_of_total
FROM category_sales
ORDER BY percentage_of_total DESC

-------------------------------------------------------------------------------------
  
/*===========================================
   Data Segmentation (Case When Statement)
=============================================
>> Group the data based on a specific range.
>> Helps understand the correlation between two measures.
> ex: [Measure] BY [Measure]
> ex: Total Products BY Sales Range
> ex: Total Customers BY Age Group */

-- Segment products into cost ranges and count how many products fall into each segment.
WITH product_segment AS(
SELECT
	product_key,
	product_name,
	cost,
	CASE WHEN cost < 100 THEN 'Below 100'
		 WHEN cost BETWEEN 100 AND 500 THEN '100-500'
		 WHEN cost BETWEEN 500 AND 1000 THEN '500-1000'
		 ELSE 'Above 1000'
	END cost_range
FROM gold.dim_products
)
SELECT
	cost_range,
	COUNT(product_key) AS total_products
FROM product_segment
GROUP BY cost_range
ORDER BY total_products DESC




/*
Group customers into three segments based on their spending behavior:
	- VIP: Customers with at least 12 months of history and spending more that 5,000.
	- Regular: Csutomers with at least 12 months of history but spending 5,000 or less.
	- New: Customers with a lifespan less that 12 months.
And find the total number of customers by each group.
*/
WITH customer_spinding AS(
SELECT
	c.customer_key,
	SUM(sales_amount) total_spending,
	MIN(order_date) AS first_order,
	MAX(order_date) AS last_orders,
	DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan
FROM gold.dim_customers c
INNER JOIN gold.fact_sales s
ON c.customer_key = s.customer_key
GROUP BY c.customer_key
)
SELECT
	customer_segment,
	COUNT(customer_key) AS total_customers
FROM(
SELECT
customer_key,
CASE 
	WHEN lifespan >= 12 AND total_spending > 5000 THEN 'VIP'
	WHEN lifespan >= 12 AND total_spending <= 5000 THEN 'Regular'
	ELSE 'New'
END customer_segment
FROM customer_spinding)t
GROUP BY customer_segment
ORDER BY total_customers DESC;

-------------------------------------------------------------------------------------


/*===========================================
		      		Customer Report
=============================================
Purpose:
	- This report consolidates key customer metrics and behaviors


Highlights:
	1. Gather essential fields such as names, ages and transaction details.
	2. Segments customerss into categories (VIP, Regular, New) and age groups.
	3. Aggregates customer-level metrics:
		- total orders
		- total sales
		- total quantity purchased
		- total products
		-lifespan (in months)
	4. Calculates valuable KPIs:
		 - recency (months since last order)
		 - average order value
		 - average monthly spend
*/

CREATE VIEW gold.report_customers AS
WITH base_query AS(
/*----------------------------------------------------------------------------
1) Base Query: Retrieves core columns from tables.
-----------------------------------------------------------------------------*/
SELECT
	s.order_number,
	s.product_key,
	s.order_date,
	s.sales_amount,
	s.quantity,
	c.customer_key,
	c.customer_number,
	CONCAT(c.first_name,' ', c.last_name) AS cusotmer_name,
	DATEDIFF(YEAR, c.birthdate, GETDATE()) AS age
FROM gold.fact_sales s
LEFT JOIN gold.dim_customers c
ON s.customer_key = c.customer_key
WHERE order_date IS NOT NULL
)
, customer_aggregation AS(
/*----------------------------------------------------------------------------
2) Customer Aggregations: Summarizes key maetrics at the cusotmer level
-----------------------------------------------------------------------------*/
SELECT 
	customer_key,
	customer_number,
	cusotmer_name,
	age,
	COUNT(DISTINCT order_number) AS total_orders,
	SUM(sales_amount) AS total_sales,
	SUM(quantity) AS total_quantity,
	COUNt(DISTINCT product_key) AS total_products,
	MAX(order_date) AS last_order_date,
	DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan
FROM base_query
GROUP BY
	customer_key,
	customer_number,
	cusotmer_name,
	age
)
SELECT
	customer_key,
	customer_number,
	cusotmer_name,
	age,
	CASE
		WHEN age < 20 THEN 'Under 20'
		WHEN age BETWEEN 20 AND 29 THEN '20-29'
		WHEN age BETWEEN 30 AND 39 THEN '30-39'
		WHEN age BETWEEN 40 AND 49 THEN '40-49'
	ELSE '50 and Above'
	END age_group,
	CASE
		WHEN lifespan >= 12 AND total_sales > 5000 THEN 'VIP'
		WHEN lifespan >= 12 AND total_sales <= 5000 THEN 'Regular'
		ELSE 'New'
	END customer_segment,
	DATEDIFF(MONTH, last_order_date, GETDATE()) AS recency,
	total_orders,
	total_sales,
	total_quantity,
	total_products,
	last_order_date,
	lifespan,
	-- Compute average order value (AVO)
	CASE WHEN total_sales = 0 THEN 0
		 ELSE total_sales / total_orders
	END AS avg_order_value,
	-- Compute average monthly spend
	CASE WHEN lifespan = 0 THEN total_sales
		 ELSE total_sales / lifespan
	END AS avg_monthly_spend
FROM customer_aggregation;

-------------------------------------------------------------------------------------

/*===========================================
		      		Product Report
=============================================
Purpose:
	- This report consolidates key product metrics and behaviors


Highlights:
	1. Gather essential fields such as product names, category subcategory and cost.
	2. Segments products by revenue to dientify High-Performers, Mid-Range or Low Performers
	3. Aggregates product-level metrics:
		- total orders
		- total sales
		- total quantity sold
		- total cusotmers (unique)
		-lifespan (in months)
	4. Calculates valuable KPIs:
		 - recency (months since last order)
		 - average order revenue (AOR)
		 - average monthly revenue
*/


CREATE VIEW gold.report_products AS
WITH base_query AS (
SELECT
	s.order_number,
	s.order_date,
	s.customer_key,
	s.sales_amount,
	s.quantity,
	p.product_key,
	p.product_name,
	p.category,
	p.subcategory,
	p.cost
FROM gold.fact_sales s
INNER JOIN gold.dim_products p
ON s.product_key = p.product_key
WHERE order_date IS NOT NULL
),
product_aggregations AS(
SELECT 
	product_key,
	product_name,
	category,
	subcategory,
	cost,
	DATEDIFF(MONTH, MIN(order_date), MAX(order_date)) AS lifespan,
	MAX(order_date) AS last_sale_date,
	COUNT(DISTINCT order_number) AS total_orders,
	COUNT(DISTINCT customer_key) AS total_customers,
	SUM(sales_amount) AS total_sales,
	SUM(quantity) AS total_quantity,
	ROUND(AVG(CAST(sales_amount AS FLOAT) / NULLIF(quantity,0)), 1) AS avg_selling_price
FROM base_query
GROUP BY 
	product_key,
	product_name,
	category,
	subcategory,
	cost)
SELECT
	product_key,
	product_name,
	category,
	subcategory,
	cost,
	last_sale_date,
	-- recency (months since last order)
	DATEDIFF(month, last_sale_date, GETDATE()) AS recency_in_months,
	CASE WHEN total_sales > 50000 THEN 'High-Performers'
		 WHEN total_sales >= 10000 THEN 'Mid-Range'
		 ELSE 'Low Performers'
	END AS product_segment,
	lifespan,
	total_orders,
	total_sales,
	total_quantity,
	total_customers,
	avg_selling_price,
	-- average order revenue (AOR)
	CASE WHEN total_orders = 0 THEN 0
		 ELSE total_sales / total_orders
	END AS avg_order_revenue,
	-- average monthly revenue
	CASE WHEN lifespan = 0 THEN total_sales
		 ELSE total_sales / lifespan
	END AS avg_monthly_revenue
FROM product_aggregations 

