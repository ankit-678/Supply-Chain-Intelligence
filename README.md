# DataCo Supply Chain --- Late Delivery Risk Prediction

An end-to-end **Supply Chain Analytics + Machine Learning** project
built on the **DataCo Smart Supply Chain** dataset.

The project combines **SQL Server**, **Python / scikit-learn / XGBoost /
SHAP**, and **Power BI** to move from raw supply-chain data to validated
business KPIs, a late-delivery prediction model, scored test-set
predictions, and an interactive BI dashboard.

> **Dataset source:** [DataCo Smart Supply Chain for Big Data Analysis
> ---
> Kaggle](https://www.kaggle.com/datasets/shashwatwork/dataco-smart-supply-chain-for-big-data-analysis)

------------------------------------------------------------------------

## Project Overview

The core business problem is:

> **Can we identify orders that are more likely to be delivered late
> using information available when the order is placed?**

The project follows this pipeline:

``` text
DataCo Smart Supply Chain Dataset
                │
                ▼
        SQL Server / SSMS
   Data Quality + Business Analysis
                │
                ▼
        Feature Engineering
                │
                ▼
       ML_Delivery_Risk.csv
                │
                ▼
      Python / Jupyter Notebook
   EDA → Modeling → Evaluation → SHAP
                │
        ┌───────┴────────┐
        ▼                ▼
delivery_risk_model.pkl  scored_predictions.csv
(Saved RF model)         (Test-set predictions)
        │                │
        └───────┬────────┘
                ▼
             Power BI
  Business Dashboard + Predicted Risk
```

------------------------------------------------------------------------

# 1. Project Objectives

### Business Objectives

-   Measure overall delivery performance.
-   Identify late-delivery patterns by shipping mode, market, region,
    category, and time.
-   Understand sales, category, customer, department, regional, and
    order-status performance.
-   Provide an operational view of orders that the ML model considers
    higher risk.

### Machine Learning Objective

Predict:

``` text
Late_delivery_risk
1 = Late
0 = On-Time
```

using only information that is available at order placement.

The model deliberately excludes `Days_for_shipping_real`, because that
field is used to derive the target and would expose the actual delivery
outcome.

------------------------------------------------------------------------

# 2. Dataset

The project uses the **DataCo Smart Supply Chain for Big Data Analysis**
dataset from Kaggle.

**Source:**\
https://www.kaggle.com/datasets/shashwatwork/dataco-smart-supply-chain-for-big-data-analysis

The modeling dataset contains:

-   **180,519 order-item rows**
-   **16 total fields:** 15 input features + 1 binary target
-   Target: `Late_delivery_risk`
-   `1` = late delivery
-   `0` = on-time delivery

### Important Grain Note

The source data is at **order-item level**, not one row per unique
order.

Therefore:

``` text
180,519 order-item rows
        ≠
number of distinct orders
```

The SQL analysis explicitly checks both `Order_Id` and `Order_Item_Id`
to understand this grain.

------------------------------------------------------------------------

# 3. SQL Server --- Phase 1

File:

``` text
sql/01_Phase1_Data_Quality_Business_Analysis.sql
```

The first SQL phase validates the raw dataset and creates
business-facing analysis queries.

## Data Quality Checks

The script covers:

-   Table discovery
-   Schema inspection
-   Row and column counts
-   Null-value checks
-   Order vs. order-item grain checks
-   Duplicate `Order_Item_Id` checks
-   Customer consistency within orders
-   Delivery status vs. late-risk consistency
-   Date-range validation
-   Invalid shipping-date checks
-   Negative shipping-day checks
-   Categorical value counts
-   Financial-field sanity checks
-   Target-label validation

### Late Delivery Label Validation

The project verifies that:

``` sql
Late_delivery_risk =
    CASE
        WHEN Days_for_shipping_real > Days_for_shipment_scheduled
        THEN 1
        ELSE 0
    END
```

The validation query is designed to return:

``` text
MismatchRecords = 0
```

when the stored target matches the stated definition.

------------------------------------------------------------------------

# 4. SQL Server --- Business Analysis

Phase 1 also contains business KPI queries used to support the Power BI
delivery analysis.

The analysis includes:

-   Overall delivery performance
-   Delivery performance by region
-   Delivery performance by shipping mode
-   Delivery performance by market
-   Delivery performance by product category
-   Region + shipping-mode risk
-   Monthly delivery performance
-   High-volume/high-risk regions
-   High-volume/high-risk region + shipping-mode combinations
-   Late rate by scheduled shipping days
-   Scheduled vs. actual shipping-day distribution

### Core Delivery KPIs

The SQL calculates:

-   `TotalOrders`
-   `LateOrders`
-   `OnTimeOrders`
-   `LateDeliveryRate`

The KPIs use **distinct orders**, while the underlying dataset is at
order-item level.

------------------------------------------------------------------------

# 5. SQL Server --- Phase 2 Feature Engineering

File:

``` text
sql/02_Phase2_Feature_Engineering.sql
```

Phase 2 creates the modeling table:

``` text
ML_Delivery_Risk
```

The table contains only features selected for the prediction task.

## Order-Time Features

``` text
OrderYear
OrderMonth
OrderDayOfWeek
```

## Operational Features

``` text
Shipping_Mode
Days_for_shipment_scheduled
Market
Order_Region
Customer_Segment
Department_Name
Category_Name
```

## Order / Product Features

``` text
Order_Item_Quantity
Order_Item_Product_Price
Order_Item_Discount_Rate
Sales
Order_Item_Profit_Ratio
```

## Target

``` text
Late_delivery_risk
```

### Deliberate Exclusion

``` text
Days_for_shipping_real
```

is excluded from the model inputs because it is used to determine
whether an order was actually late.

------------------------------------------------------------------------

# 6. ML Dataset Export

The SQL table `ML_Delivery_Risk` was exported as:

``` text
data/ML_Delivery_Risk.csv
```

The CSV was exported **without a header row**.

The Python notebook therefore assigns the column names manually when
loading the file:

``` python
columns = [
    "OrderYear",
    "OrderMonth",
    "OrderDayOfWeek",
    "Shipping_Mode",
    "Days_for_shipment_scheduled",
    "Market",
    "Order_Region",
    "Customer_Segment",
    "Department_Name",
    "Category_Name",
    "Order_Item_Quantity",
    "Order_Item_Product_Price",
    "Order_Item_Discount_Rate",
    "Sales",
    "Order_Item_Profit_Ratio",
    "Late_delivery_risk"
]
```

------------------------------------------------------------------------

# 7. Python Machine Learning

Notebook:

``` text
notebooks/DataCo_Supply_Chain_ML_documented.ipynb
```

The notebook covers the complete ML workflow:

1.  Data loading
2.  Exploratory data analysis
3.  Data-type inspection
4.  Missing-value checks
5.  Target/class-balance analysis
6.  Feature/target split
7.  Train/test split
8.  Numerical/categorical feature identification
9.  Preprocessing
10. Logistic Regression baseline
11. Random Forest
12. Feature importance
13. Sensitivity analysis
14. Model comparison
15. Confusion matrix
16. ROC curve
17. Leakage/dominant-feature investigation
18. Additional EDA
19. Cross-validation
20. Hyperparameter tuning
21. XGBoost comparison
22. Precision/Recall threshold analysis
23. Class-weighted Random Forest
24. SHAP explainability
25. Model persistence
26. Prediction scoring
27. Power BI prediction export

------------------------------------------------------------------------

# 8. Preprocessing

The notebook separates:

### Categorical Features

Examples include:

-   `Shipping_Mode`
-   `Market`
-   `Order_Region`
-   `Customer_Segment`
-   `Department_Name`
-   `Category_Name`

These are transformed using:

``` python
OneHotEncoder(handle_unknown="ignore")
```

### Numerical Features

Numerical variables are standardized using:

``` python
StandardScaler()
```

The preprocessing and model are combined into a scikit-learn `Pipeline`.

------------------------------------------------------------------------

# 9. Train/Test Split

The dataset is split using:

``` text
80% Training
20% Testing
```

with:

``` python
random_state=42
stratify=y
```

The stratified split preserves the late/on-time class distribution
between training and testing data.

------------------------------------------------------------------------

# 10. Models Tested

The project evaluates:

-   Logistic Regression
-   Logistic Regression with threshold adjustment
-   Random Forest
-   Random Forest without `Shipping_Mode`
-   Class-weighted Random Forest
-   Tuned Random Forest
-   XGBoost

------------------------------------------------------------------------

# 11. Model Performance

  ------------------------------------------------------------------------------
  Model             Accuracy    Precision       Recall     F1 Score      ROC-AUC
  ------------- ------------ ------------ ------------ ------------ ------------
  Logistic            0.6958       0.8504       0.5402       0.6607       0.7292
  Regression                                                        

  Logistic            0.6859       0.7770       0.5990       0.6765          ---
  Regression                                                        
  (Threshold                                                        
  0.40)                                                             

  Random Forest   **0.6977**       0.8375       0.5567       0.6688       0.7382

  Random Forest       0.6898       0.7947       0.5857       0.6743       0.7344
  (Without                                                          
  Shipping                                                          
  Mode)                                                             

  Random Forest          ---          ---          ---          ---       0.7383
  (Tuned)                                                           

  Random Forest          ---          ---       0.5419          ---          ---
  (Class                                                            
  Weighted)                                                         

  **XGBoost**         0.6972       0.8349       0.5580       0.6689   **0.7414**
  ------------------------------------------------------------------------------

### Interpretation

-   **XGBoost** achieved the highest ROC-AUC: **0.7414**.
-   **Random Forest** achieved the highest reported accuracy among the
    main models: **69.77%**.
-   The models consistently show relatively high precision but lower
    recall.
-   Threshold tuning improves recall but reduces accuracy and precision.
-   Simple class weighting did not provide a meaningful recall
    improvement.

------------------------------------------------------------------------

# 12. Important ML Finding

The most important modeling finding is the dominance of:

``` text
Days_for_shipment_scheduled
Shipping_Mode
```

The analysis found that `Shipping_Mode` and
`Days_for_shipment_scheduled` are mechanically linked:

``` text
Same Day       → 0 scheduled days
First Class    → 1 scheduled day
Second Class   → 2 scheduled days
Standard Class → 4 scheduled days
```

The relationship has effectively zero variance.

### Sensitivity Test

Using only:

``` text
Days_for_shipment_scheduled
```

produces accuracy very close to the full Random Forest.

When both:

``` text
Shipping_Mode
Days_for_shipment_scheduled
```

are removed, model performance drops to approximately:

``` text
Accuracy  = 0.5482
ROC-AUC   = 0.5227
```

This is only slightly better than the majority-class baseline.

### Interpretation

The model is therefore learning a large amount from the company's
**shipping-time policy** rather than discovering strong independent
signals from region, category, discounts, or order timing.

This should be treated as an important model limitation.

It is **not treated as classic target leakage** in this project because
`Days_for_shipping_real`, the field used to derive the target itself, is
excluded from the model inputs.

------------------------------------------------------------------------

# 13. Model Explainability

The notebook uses:

``` text
SHAP
```

on a 2,000-row test-set sample to inspect which transformed features
influence model predictions.

The SHAP analysis is used as an independent check against the Random
Forest's built-in feature importance.

The explainability analysis supports the same overall conclusion:

> Shipping-related scheduling information dominates the model's
> predictive behavior.

------------------------------------------------------------------------

# 14. Cross-Validation & Hyperparameter Tuning

The notebook performs 5-fold ROC-AUC cross-validation.

The observed mean ROC-AUC is approximately:

``` text
0.6493
```

with noticeable variation between folds.

Randomized hyperparameter search was also performed.

The best search result was approximately:

``` text
n_estimators = 200
min_samples_leaf = 10
max_features = sqrt
max_depth = None
```

with a best CV ROC-AUC around:

``` text
0.7383
```

This is essentially the same as the original Random Forest performance,
so tuning did not produce a meaningful improvement.

------------------------------------------------------------------------

# 15. Saved Machine Learning Model

File:

``` text
models/delivery_risk_model.pkl
```

The notebook saves the trained Random Forest pipeline using:

``` python
joblib.dump(random_forest_model, "delivery_risk_model.pkl")
```

The saved pipeline can later be reloaded to score new orders without
retraining the model.

------------------------------------------------------------------------

# 16. Scored Predictions

File:

``` text
data/scored_predictions.csv
```

The saved model is used to score the test set.

The prediction file contains:

``` text
OrderYear
OrderMonth
OrderDayOfWeek
Shipping_Mode
Days_for_shipment_scheduled
Market
Order_Region
Customer_Segment
Department_Name
Category_Name
Order_Item_Quantity
Order_Item_Product_Price
Order_Item_Discount_Rate
Sales
Order_Item_Profit_Ratio
Actual_Late_Risk
Predicted_Late_Risk
Predicted_Probability
```

### Prediction Fields

`Actual_Late_Risk`

The actual target value from the test set.

`Predicted_Late_Risk`

The model's binary prediction.

`Predicted_Probability`

The model's estimated probability of late delivery.

------------------------------------------------------------------------

# 17. Power BI Dashboard

Power BI file:

``` text
dashboard/Sales Analysis.pbix
```

The report contains **three pages**.

------------------------------------------------------------------------

## Page 1 --- Delivery Performance

The first page focuses on historical delivery performance.

### KPI Cards

-   Total Orders
-   Late Orders
-   Late Delivery Rate
-   Average Scheduled Days
-   On-Time Orders
-   Average Actual Days

### Visuals

-   Delivery Status
-   Shipping Mode Performance
-   Late Delivery Rate by Shipping Mode
-   Monthly Delivery Trend
-   Market Order Volume
-   Market-based delivery analysis/map

This page answers:

> **How is the supply chain performing in terms of delivery?**

------------------------------------------------------------------------

# 18. Page 2 --- Sales & Category Performance

This page focuses on broader business performance.

### Visuals

-   Category Sales Performance
-   Customer Segment Revenue
-   Department Profitability
-   Order Status Distribution
-   Regional Order Quantity
-   Top Products by Order Volume

The page answers:

> **Where is business volume and performance concentrated across
> categories, customers, departments, regions, and products?**

------------------------------------------------------------------------

# 19. Page 3 --- Predicted Risk

This page connects the Python ML model directly to Power BI through:

``` text
scored_predictions.csv
```

### 1. Risk-Scored Order Table

The table shows prediction-related information including:

-   Order Region
-   Customer Segment
-   Predicted Probability
-   Predicted Late Risk

The table is ordered to surface higher predicted risk.

### 2. Prediction Probability Distribution

A binned column chart shows how model-predicted probabilities are
distributed across the test set.

### 3. Model Accuracy

A Power BI KPI displays the Random Forest model accuracy:

``` text
69.77%
```

### 4. Risk Category Breakdown

A visual summarizes orders by the dashboard's risk categories.

### 5. Average Predicted Risk by Shipping Mode

Compares predicted risk across:

-   Shipping modes

### 6. Confusion Matrix

A matrix compares:

``` text
Actual_Late_Risk
vs.
Predicted_Late_Risk
```

This helps identify correct predictions and classification errors.

### 7. Price vs. Risk by Region

A scatter visual compares:

``` text
Order Item Product Price
vs.
Predicted Probability
```

with region used as the geographic/business breakdown.

### Page 3 Purpose

This page answers:

> **What does the ML model predict for individual orders, how confident
> is it, and where are the model's risks and errors concentrated?**

------------------------------------------------------------------------

# 20. Business Recommendations

### 1. Use the model as a first-pass triage tool

The model can help prioritize orders for review rather than acting as a
fully automated decision system.

### 2. Prioritize shipping-schedule risk

The strongest predictive signal comes from scheduled delivery time and
its relationship with shipping mode.

### 3. Monitor Standard Class

The analysis indicates that Standard Class carries higher predicted risk
and should receive additional operational attention.

### 4. Improve Recall

The model's recall for the late class is approximately 0.54--0.59
depending on the model and threshold.

If missing an actual late order is more expensive than investigating a
false alarm, future work should prioritize recall.

------------------------------------------------------------------------

# 21. Limitations

The project has several important limitations:

-   The strongest model signal comes from shipping schedule information.
-   `Shipping_Mode` and `Days_for_shipment_scheduled` encode closely
    related information.
-   Other features currently contribute comparatively little independent
    predictive signal.
-   Model recall is not high enough for fully automated intervention.
-   `scored_predictions.csv` represents the test set, not the entire
    dataset.
-   The current feature set does not contain richer operational
    information such as carrier history, warehouse backlog, or real-time
    capacity.
-   The model should not be interpreted as a perfect causal explanation
    of late deliveries.

------------------------------------------------------------------------

# 22. Future Improvements

Potential improvements include:

-   Add carrier-level historical performance.
-   Add warehouse/origin information.
-   Add historical backlog or capacity features.
-   Add seasonal and holiday demand signals.
-   Engineer historical delivery-performance features.
-   Tune the classification threshold specifically for recall.
-   Test additional gradient-boosting models.
-   Deploy the saved model behind an API.
-   Automate prediction scoring for new orders.
-   Connect future predictions to Power BI for ongoing monitoring.
-   Convert repeated SQL KPI queries into reusable SQL views.

------------------------------------------------------------------------

# 23. Technology Stack

### Database / SQL

-   SQL Server
-   SQL Server Management Studio
-   T-SQL

### Python / Machine Learning

-   Python
-   pandas
-   NumPy
-   scikit-learn
-   XGBoost
-   SHAP
-   joblib
-   Jupyter Notebook

### Business Intelligence

-   Microsoft Power BI
-   Power BI Desktop

### Visualization

-   Matplotlib
-   Seaborn
-   Power BI native visuals

------------------------------------------------------------------------

# 24. Repository Structure

Recommended GitHub structure:

``` text
DataCo-Supply-Chain-Late-Delivery/
│
├── README.md
│
├── sql/
│   ├── 01_Phase1_Data_Quality_Business_Analysis.sql
│   └── 02_Phase2_Feature_Engineering.sql
│
├── notebooks/
│   └── DataCo_Supply_Chain_ML_documented.ipynb
│
├── data/
│   ├── ML_Delivery_Risk.csv
│   └── scored_predictions.csv
│
├── models/
│   └── delivery_risk_model.pkl
│
└── dashboard/
    └── Sales Analysis.pbix
```

The original Kaggle dataset itself does not need to be copied into this
repository; the README provides the source link.

------------------------------------------------------------------------

# 25. How to Reproduce the Project

### Step 1 --- Obtain the Dataset

Download the DataCo Smart Supply Chain dataset from Kaggle.

### Step 2 --- Load into SQL Server

Create the database and load the source DataCo table.

Run:

``` text
sql/01_Phase1_Data_Quality_Business_Analysis.sql
```

to perform validation and business analysis.

### Step 3 --- Build the ML Dataset

Run:

``` text
sql/02_Phase2_Feature_Engineering.sql
```

This creates:

``` text
ML_Delivery_Risk
```

Export the table to:

``` text
ML_Delivery_Risk.csv
```

### Step 4 --- Run the Notebook

Open:

``` text
notebooks/DataCo_Supply_Chain_ML_documented.ipynb
```

Install the required Python packages:

``` bash
pip install pandas numpy scikit-learn matplotlib seaborn xgboost shap joblib
```

Run the notebook from top to bottom.

### Step 5 --- Generate the Model

The notebook trains the models and saves:

``` text
delivery_risk_model.pkl
```

### Step 6 --- Generate Predictions

The notebook scores the test set and exports:

``` text
scored_predictions.csv
```

### Step 7 --- Open Power BI

Open:

``` text
dashboard/Sales Analysis.pbix
```

The report contains:

``` text
Page 1 → Delivery Performance
Page 2 → Sales & Category Performance
Page 3 → Predicted Risk
```

------------------------------------------------------------------------

# 26. Project Outcome

This project demonstrates a complete end-to-end analytics workflow:

``` text
Raw Supply Chain Data
        ↓
SQL Data Quality Checks
        ↓
Business KPI Analysis
        ↓
Feature Engineering
        ↓
Exploratory Data Analysis
        ↓
Machine Learning
        ↓
Model Evaluation
        ↓
Feature Importance / SHAP
        ↓
Saved Model
        ↓
Test-Set Predictions
        ↓
Power BI Dashboard
        ↓
Predicted-Risk Monitoring
```

The project brings together **SQL, data analysis, machine learning,
explainability, prediction scoring, and Power BI** into one practical
supply-chain analytics solution.

------------------------------------------------------------------------

## Author

**ANKITA MOHAPATRA**

Built as an end-to-end portfolio project demonstrating:

**SQL → Python → Machine Learning → Explainable AI → Power BI**

## Power BI Dashboard

The Power BI report contains three pages. Dashboard screenshots are included below.

### Page 1 — Delivery Performance

![Delivery Performance Dashboard](./IMAGES/Delivery%20Performance.png)

This page focuses on historical delivery performance, including order KPIs, delivery status, shipping-mode performance, monthly trends, and market-level analysis.

### Page 2 — Sales & Category Performance

![Sales & Category Performance Dashboard](./IMAGES/Sales%20%26%20Category%20Performance.png)

This page focuses on sales and operational performance across categories, customer segments, departments, products, regions, and order status.

### Page 3 — Predicted Risk

![Predicted Risk Dashboard](./IMAGES/Predicted%20Risk.png)

This page connects the machine-learning prediction output to Power BI and provides risk-scored orders, probability analysis, model accuracy, confusion-matrix analysis, shipping-mode risk, and order-value versus predicted-risk analysis.

