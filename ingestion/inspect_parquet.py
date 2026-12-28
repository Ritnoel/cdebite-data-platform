import pandas as pd

# df = pd.read_parquet("data/users.parquet")
# df = pd.read_parquet("data/orders.parquet")
# df = pd.read_parquet("data/couriers.parquet")
# df = pd.read_parquet("data/order_items.parquet")
# df = pd.read_parquet("data/payments.parquet")
# df = pd.read_parquet("data/courier_shifts_incentives.parquet")
# df = pd.read_parquet("data/marketing_campaigns_promos.parquet")
# df = pd.read_parquet("data/restuarant_commission_contracts.parquet")
df = pd.read_parquet("data/support_refunds_disputes.parquet")

print(df.dtypes)
print(df.head())
# print(df["delivery_fee"])


# import pyarrow.parquet as pq

# table = pq.read_table("data/part-000.snappy.parquet")

# print(table.schema)
