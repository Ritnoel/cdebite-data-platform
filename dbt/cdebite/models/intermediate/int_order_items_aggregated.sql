select order_id, sum(quantity) as total_quantity, sum(line_total) as total_items_amount
from {{ref('stg_order_items')}}
group by order_id