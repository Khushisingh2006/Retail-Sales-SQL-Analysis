"""
generate_data.py
Builds a realistic relational retail dataset:
  - dim_customers
  - dim_products
  - dim_stores
  - fact_transactions  (50,000+ rows)

Run:
    python scripts/generate_data.py
Output CSVs land in /data
"""

import numpy as np
import pandas as pd
from datetime import datetime, timedelta
import random

np.random.seed(7)
random.seed(7)

N_CUSTOMERS = 4000
N_PRODUCTS = 250
N_STORES = 25
N_TRANSACTIONS = 52000

# ----------------------------------------------------------------------
# dim_customers
# ----------------------------------------------------------------------
first_names = ["Aarav","Vivaan","Aditya","Vihaan","Arjun","Sai","Reyansh","Ayaan","Ananya","Diya",
               "Saanvi","Aadhya","Kiara","Myra","Ishita","Riya","Rohan","Kabir","Advait","Neha",
               "Priya","Simran","Karan","Ritu","Aman","Pooja","Rahul","Sneha","Vikram","Anjali"]
last_names = ["Sharma","Verma","Gupta","Patel","Reddy","Iyer","Nair","Singh","Kumar","Mehta",
              "Joshi","Das","Chopra","Malhotra","Rao","Bose","Agarwal","Bhatt","Kapoor","Menon"]
cities_states = [
    ("Mumbai","Maharashtra"), ("Pune","Maharashtra"), ("Delhi","Delhi"), ("Bengaluru","Karnataka"),
    ("Chennai","Tamil Nadu"), ("Hyderabad","Telangana"), ("Kolkata","West Bengal"),
    ("Lucknow","Uttar Pradesh"), ("Ahmedabad","Gujarat"), ("Jaipur","Rajasthan"),
    ("Chandigarh","Punjab"), ("Kochi","Kerala"), ("Gurugram","Haryana"), ("Indore","Madhya Pradesh"),
    ("Nagpur","Maharashtra"),
]
segments = ["Regular","Silver","Gold","Platinum"]
seg_weights = [0.45,0.30,0.18,0.07]

customers = []
start_signup = datetime(2019,1,1)
for cid in range(1, N_CUSTOMERS+1):
    city, state = random.choice(cities_states)
    signup = start_signup + timedelta(days=random.randint(0, 2100))
    customers.append({
        "customer_id": cid,
        "customer_name": f"{random.choice(first_names)} {random.choice(last_names)}",
        "gender": random.choice(["M","F"]),
        "age": int(np.clip(np.random.normal(34, 10), 18, 70)),
        "city": city,
        "state": state,
        "signup_date": signup.strftime("%Y-%m-%d"),
        "customer_segment": np.random.choice(segments, p=seg_weights),
    })
customers_df = pd.DataFrame(customers)
customers_df.to_csv("data/customers.csv", index=False)

# ----------------------------------------------------------------------
# dim_products
# ----------------------------------------------------------------------
category_map = {
    "Electronics": ["Headphones","Smartphone","Laptop","Smartwatch","Speaker","Power Bank","Tablet","Camera","Router","Earbuds"],
    "Fashion": ["T-Shirt","Kurti","Running Shoes","Handbag","Sunglasses","Formal Shirt","Jeans","Watch","Backpack","Jacket"],
    "Home & Kitchen": ["Mixer Grinder","Air Fryer","Cookware Set","Bedsheet","Water Bottle","LED Bulb","Vacuum Cleaner","Cooker","Curtains","Storage Box"],
    "Grocery": ["Basmati Rice","Cooking Oil","Green Tea","Dry Fruits","Spices Combo","Atta","Pulses","Snacks Pack"],
    "Beauty": ["Face Wash","Shampoo","Perfume","Trimmer","Skincare Kit","Hair Dryer","Makeup Kit"],
    "Sports": ["Yoga Mat","Dumbbells","Cricket Bat","Football","Resistance Bands","Cycling Helmet","Treadmill"],
    "Stationery": ["Notebook Set","Pen Pack","Backpack Organizer","Desk Lamp","Art Kit"],
}
brands = ["Nova","Zentra","Urbano","Prime","Craftly","Everest","Meadow","Nimbus","Vertex","Cobalt"]

products = []
pid = 1
for category, items in category_map.items():
    for item in items:
        for variant in range(1, 5):  # multiple brand/variant SKUs per item
            low, high = {
                "Electronics": (799, 55000), "Fashion": (299, 4500), "Home & Kitchen": (349, 12000),
                "Grocery": (99, 1200), "Beauty": (99, 2500), "Sports": (299, 15000), "Stationery": (49, 1500),
            }[category]
            unit_price = round(np.random.uniform(low, high), 2)
            unit_cost = round(unit_price * np.random.uniform(0.55, 0.78), 2)
            products.append({
                "product_id": pid,
                "product_name": f"{random.choice(brands)} {item}",
                "category": category,
                "sub_category": item,
                "unit_price": unit_price,
                "unit_cost": unit_cost,
            })
            pid += 1
            if pid > N_PRODUCTS:
                break
        if pid > N_PRODUCTS:
            break
    if pid > N_PRODUCTS:
        break
products_df = pd.DataFrame(products)
products_df.to_csv("data/products.csv", index=False)

# ----------------------------------------------------------------------
# dim_stores
# ----------------------------------------------------------------------
store_types = ["Flagship","Mall Outlet","High Street","Express"]
regions = {"Maharashtra":"West","Delhi":"North","Karnataka":"South","Tamil Nadu":"South",
           "Telangana":"South","West Bengal":"East","Uttar Pradesh":"North","Gujarat":"West",
           "Rajasthan":"North","Punjab":"North","Kerala":"South","Haryana":"North","Madhya Pradesh":"Central"}

stores = []
used_cities = random.sample(cities_states, min(N_STORES, len(cities_states)))
while len(used_cities) < N_STORES:
    used_cities.append(random.choice(cities_states))
for sid, (city, state) in enumerate(used_cities[:N_STORES], start=1):
    stores.append({
        "store_id": sid,
        "store_name": f"{city} {random.choice(store_types)}",
        "city": city,
        "state": state,
        "region": regions.get(state, "Other"),
        "store_type": random.choice(store_types),
    })
stores_df = pd.DataFrame(stores)
stores_df.to_csv("data/stores.csv", index=False)

# ----------------------------------------------------------------------
# fact_transactions
# ----------------------------------------------------------------------
payment_modes = ["Credit Card","Debit Card","UPI","Cash","Net Banking"]
pay_weights = [0.22,0.18,0.32,0.18,0.10]
channels = ["In-Store","Online"]
chan_weights = [0.62,0.38]

start_date = datetime(2022,1,1)
end_date = datetime(2024,12,31)
span_days = (end_date - start_date).days

customer_ids = customers_df["customer_id"].tolist()
product_rows = products_df.set_index("product_id")
product_ids = products_df["product_id"].tolist()
store_ids = stores_df["store_id"].tolist()

# skew: some customers buy more often (loyal), some products sell more (popular)
customer_weights = np.random.dirichlet(np.ones(len(customer_ids)) * 0.6)
product_weights = np.random.dirichlet(np.ones(len(product_ids)) * 0.5)

rows = []
order_id = 500000
for i in range(1, N_TRANSACTIONS + 1):
    if i % 3 == 0:  # roughly every 3rd line item starts a new order id
        order_id += 1
    cust = int(np.random.choice(customer_ids, p=customer_weights))
    prod = int(np.random.choice(product_ids, p=product_weights))
    store = random.choice(store_ids)
    unit_price = float(product_rows.loc[prod, "unit_price"])
    unit_cost = float(product_rows.loc[prod, "unit_cost"])
    quantity = int(np.random.choice([1,1,1,2,2,3,4], p=[0.4,0.2,0.1,0.15,0.08,0.05,0.02]))
    discount_pct = int(np.random.choice([0,5,10,15,20,25], p=[0.35,0.20,0.18,0.15,0.08,0.04]))
    gross = round(unit_price * quantity, 2)
    discount_amt = round(gross * discount_pct / 100, 2)
    total_amount = round(gross - discount_amt, 2)
    cost = round(unit_cost * quantity, 2)
    profit = round(total_amount - cost, 2)
    tdate = start_date + timedelta(days=random.randint(0, span_days))

    rows.append({
        "transaction_id": i,
        "order_id": order_id,
        "customer_id": cust,
        "product_id": prod,
        "store_id": store,
        "transaction_date": tdate.strftime("%Y-%m-%d"),
        "quantity": quantity,
        "unit_price": unit_price,
        "discount_pct": discount_pct,
        "discount_amount": discount_amt,
        "total_amount": total_amount,
        "profit": profit,
        "payment_mode": np.random.choice(payment_modes, p=pay_weights),
        "channel": np.random.choice(channels, p=chan_weights),
    })

transactions_df = pd.DataFrame(rows)
transactions_df.sort_values("transaction_date", inplace=True)
transactions_df.reset_index(drop=True, inplace=True)
transactions_df.to_csv("data/transactions.csv", index=False)

print(f"customers.csv     -> {len(customers_df):,} rows")
print(f"products.csv      -> {len(products_df):,} rows")
print(f"stores.csv        -> {len(stores_df):,} rows")
print(f"transactions.csv  -> {len(transactions_df):,} rows")
