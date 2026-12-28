select 
    o.order_id,
    o.user_id,
    o.restaurant_id,
    o.courier_id,
    o.promo_code,
    o.order_status,
    o.subtotal_amount,
    o.delivery_fee,
    o.discount_amount,
    o.total_amount,
    o.placed_at,
    o.delivered_at,
    oi.total_quantity, 
    oi.total_items_amount,
    p.total_attempts,
    p.successful_attempts,
    p.total_amount_paid,
    gps.total_gps_pings,
    gps.average_speed_kmh,
    s.ticket_id,
    s.reason,
    s.refund_amount,
    s.status as support_status,
    s.created_at as support_created
from {{ref('stg_orders')}} AS o
left join {{ref('int_order_items_aggregated')}} AS oi
on oi.order_id = o.order_id
left join {{ref('int_payments_by_order')}} AS p
on o.order_id = p.order_id
left join {{ref('int_driver_gps_pings_by_order')}} as gps
on o.order_id = gps.order_id
and o.courier_id = gps.courier_id
left join {{ref('stg_support_refunds_disputes')}} as s
on o.order_id = s.order_id