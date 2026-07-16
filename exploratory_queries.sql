/* ============================================================
   SBI Life Campaign Performance Dashboard
   Exploratory & Business Logic Queries (T-SQL)
   ============================================================ */

/* ------------------------------------------------------------
   1. Overall KPIs (sanity check against Power BI cards)
   ------------------------------------------------------------ */
SELECT
    COUNT(DISTINCT f.CampaignKey)                          AS Total_Campaigns,
    SUM(f.Revenue)                                          AS Total_Revenue,
    SUM(f.Profit)                                           AS Total_Profit,
    SUM(f.CampaignCost)                                     AS Total_Cost,
    CAST(SUM(f.Profit) AS FLOAT) / NULLIF(SUM(f.CampaignCost), 0)     AS Overall_ROI,
    CAST(SUM(f.Conversions) AS FLOAT) / NULLIF(SUM(f.Leads), 0)       AS Overall_Conversion_Rate
FROM Fact_Campaign_Performance f;


/* ------------------------------------------------------------
   2. Top 10 campaigns by revenue (used in Executive Overview table)
   ------------------------------------------------------------ */
SELECT TOP 10
    c.CampaignName,
    SUM(f.Revenue)                                          AS Total_Revenue,
    CAST(SUM(f.Profit) AS FLOAT) / NULLIF(SUM(f.CampaignCost), 0)     AS ROI,
    CAST(SUM(f.Conversions) AS FLOAT) / NULLIF(SUM(f.Leads), 0)       AS Conversion_Rate
FROM Fact_Campaign_Performance f
JOIN Dim_Campaign c ON f.CampaignKey = c.CampaignKey
GROUP BY c.CampaignName
ORDER BY Total_Revenue DESC;


/* ------------------------------------------------------------
   3. ROI % and CTR % by campaign type
   ------------------------------------------------------------ */
SELECT
    c.CampaignType,
    CAST(SUM(f.Profit) AS FLOAT) / NULLIF(SUM(f.CampaignCost), 0)     AS ROI,
    CAST(SUM(f.Clicks) AS FLOAT) / NULLIF(SUM(f.Impressions), 0)      AS CTR
FROM Fact_Campaign_Performance f
JOIN Dim_Campaign c ON f.CampaignKey = c.CampaignKey
GROUP BY c.CampaignType
ORDER BY ROI DESC;


/* ------------------------------------------------------------
   4. Channel-wise CTR and conversion rate
   ------------------------------------------------------------ */
SELECT
    ch.ChannelName,
    CAST(SUM(f.Clicks) AS FLOAT) / NULLIF(SUM(f.Impressions), 0)      AS CTR,
    CAST(SUM(f.Conversions) AS FLOAT) / NULLIF(SUM(f.Leads), 0)       AS Conversion_Rate
FROM Fact_Campaign_Performance f
JOIN Dim_Channel ch ON f.ChannelKey = ch.ChannelKey
GROUP BY ch.ChannelName
ORDER BY CTR DESC;


/* ------------------------------------------------------------
   5. Marketing funnel: Impressions -> Clicks -> Leads -> Conversions
   ------------------------------------------------------------ */
SELECT
    SUM(f.Impressions)   AS Stage_Impressions,
    SUM(f.Clicks)        AS Stage_Clicks,
    SUM(f.Leads)          AS Stage_Leads,
    SUM(f.Conversions)   AS Stage_Conversions
FROM Fact_Campaign_Performance f;


/* ------------------------------------------------------------
   6. Device-wise conversion split
   ------------------------------------------------------------ */
SELECT
    d.DeviceName,
    SUM(f.Conversions) AS Total_Conversions,
    CAST(SUM(f.Conversions) AS FLOAT) * 100.0 /
        (SELECT SUM(Conversions) FROM Fact_Campaign_Performance)      AS Pct_Share
FROM Fact_Campaign_Performance f
JOIN Dim_Device d ON f.DeviceKey = d.DeviceKey
GROUP BY d.DeviceName
ORDER BY Total_Conversions DESC;


/* ------------------------------------------------------------
   7. Age-group / gender segmentation
   (bucket Age into groups similar to the Power BI calculated column)
   ------------------------------------------------------------ */
SELECT
    CASE
        WHEN cust.Age < 25 THEN '18-24'
        WHEN cust.Age < 35 THEN '25-34'
        WHEN cust.Age < 50 THEN '35-49'
        ELSE '50+'
    END                                                       AS Age_Group,
    cust.Gender,
    CAST(SUM(f.Conversions) AS FLOAT) / NULLIF(SUM(f.Leads), 0)   AS Conversion_Rate,
    SUM(f.Revenue)                                             AS Total_Revenue
FROM Fact_Campaign_Performance f
JOIN Dim_Customer cust ON f.CustomerKey = cust.CustomerKey
GROUP BY
    CASE
        WHEN cust.Age < 25 THEN '18-24'
        WHEN cust.Age < 35 THEN '25-34'
        WHEN cust.Age < 50 THEN '35-49'
        ELSE '50+'
    END,
    cust.Gender
ORDER BY Age_Group, cust.Gender;


/* ------------------------------------------------------------
   8. Occupation-wise conversion rate
   ------------------------------------------------------------ */
SELECT
    cust.Occupation,
    CAST(SUM(f.Conversions) AS FLOAT) / NULLIF(SUM(f.Leads), 0)   AS Conversion_Rate,
    SUM(f.Revenue)                                             AS Total_Revenue
FROM Fact_Campaign_Performance f
JOIN Dim_Customer cust ON f.CustomerKey = cust.CustomerKey
GROUP BY cust.Occupation
ORDER BY Conversion_Rate DESC;


/* ------------------------------------------------------------
   9. Branch performance leaderboard
   ------------------------------------------------------------ */
SELECT
    b.BranchName,
    b.City,
    SUM(f.Revenue)      AS Total_Revenue,
    SUM(f.Conversions)  AS Total_Conversions
FROM Fact_Campaign_Performance f
JOIN Dim_Branch b ON f.BranchKey = b.BranchKey
GROUP BY b.BranchName, b.City
ORDER BY Total_Revenue DESC;


/* ------------------------------------------------------------
   10. Employee performance ranking (window function)
   ------------------------------------------------------------ */
SELECT
    e.EmployeeName,
    e.Department,
    SUM(f.Revenue)                                              AS Total_Revenue,
    RANK() OVER (ORDER BY SUM(f.Revenue) DESC)                  AS Revenue_Rank
FROM Fact_Campaign_Performance f
JOIN Dim_Employee e ON f.EmployeeKey = e.EmployeeKey
GROUP BY e.EmployeeName, e.Department
ORDER BY Revenue_Rank;


/* ------------------------------------------------------------
   11. Regional performance (for map visual validation)
   ------------------------------------------------------------ */
SELECT
    r.RegionName,
    SUM(f.Revenue)      AS Total_Revenue,
    SUM(f.Conversions)  AS Total_Conversions
FROM Fact_Campaign_Performance f
JOIN Dim_Region r ON f.RegionKey = r.RegionKey
GROUP BY r.RegionName
ORDER BY Total_Revenue DESC;


/* ------------------------------------------------------------
   12. Payment method mix
   ------------------------------------------------------------ */
SELECT
    p.PaymentMethod,
    SUM(f.Conversions)  AS Total_Conversions,
    SUM(f.Revenue)      AS Total_Revenue
FROM Fact_Campaign_Performance f
JOIN Dim_Payment p ON f.PaymentKey = p.PaymentKey
GROUP BY p.PaymentMethod
ORDER BY Total_Revenue DESC;


/* ------------------------------------------------------------
   13. Offer / discount effectiveness
   (revenue generated per unit of discount given)
   ------------------------------------------------------------ */
SELECT
    o.OfferName,
    o.DiscountPercent,
    SUM(f.Revenue)          AS Total_Revenue,
    SUM(f.DiscountAmount)   AS Total_Discount,
    CAST(SUM(f.Revenue) AS FLOAT) / NULLIF(SUM(f.DiscountAmount), 0)  AS Revenue_per_Discount_Rupee
FROM Fact_Campaign_Performance f
JOIN Dim_Offer o ON f.OfferKey = o.OfferKey
GROUP BY o.OfferName, o.DiscountPercent
ORDER BY Total_Revenue DESC;


/* ------------------------------------------------------------
   14. Product category revenue
   ------------------------------------------------------------ */
SELECT
    p.Category,
    SUM(f.Revenue) AS Total_Revenue
FROM Fact_Campaign_Performance f
JOIN Dim_Product p ON f.ProductKey = p.ProductKey
GROUP BY p.Category
ORDER BY Total_Revenue DESC;


/* ------------------------------------------------------------
   15. Monthly revenue & profit trend (Executive Overview trend line)
   ------------------------------------------------------------ */
SELECT
    dt.Year,
    dt.Month,
    dt.MonthName,
    SUM(f.Revenue)  AS Total_Revenue,
    SUM(f.Profit)   AS Total_Profit
FROM Fact_Campaign_Performance f
JOIN Dim_Date dt ON f.DateKey = dt.DateKey
GROUP BY dt.Year, dt.Month, dt.MonthName
ORDER BY dt.Year, dt.Month;


/* ------------------------------------------------------------
   16. Year-over-year revenue growth (CTE + window function)
   ------------------------------------------------------------ */
WITH YearlyRevenue AS (
    SELECT
        dt.Year,
        SUM(f.Revenue) AS Total_Revenue
    FROM Fact_Campaign_Performance f
    JOIN Dim_Date dt ON f.DateKey = dt.DateKey
    GROUP BY dt.Year
)
SELECT
    Year,
    Total_Revenue,
    LAG(Total_Revenue) OVER (ORDER BY Year)                      AS Prev_Year_Revenue,
    CAST(Total_Revenue - LAG(Total_Revenue) OVER (ORDER BY Year) AS FLOAT)
        / NULLIF(LAG(Total_Revenue) OVER (ORDER BY Year), 0)     AS YoY_Growth_Pct
FROM YearlyRevenue
ORDER BY Year;


/* ------------------------------------------------------------
   17. Customer rating distribution (histogram source)
   ------------------------------------------------------------ */
SELECT
    ROUND(CustomerRating, 0)   AS Rating_Bucket,
    COUNT(*)                   AS Num_Transactions
FROM Fact_Campaign_Performance
GROUP BY ROUND(CustomerRating, 0)
ORDER BY Rating_Bucket;


/* ------------------------------------------------------------
   18. Bounce rate vs session duration by channel
   (used to sanity-check engagement quality per channel)
   ------------------------------------------------------------ */
SELECT
    ch.ChannelName,
    AVG(f.BounceRate)           AS Avg_Bounce_Rate,
    AVG(f.SessionDuration_Min)  AS Avg_Session_Duration_Min
FROM Fact_Campaign_Performance f
JOIN Dim_Channel ch ON f.ChannelKey = ch.ChannelKey
GROUP BY ch.ChannelName
ORDER BY Avg_Bounce_Rate ASC;
