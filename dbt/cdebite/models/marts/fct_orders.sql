
WITH orders AS (

    SELECT *
    FROM {{ ref('int_orders_enriched') }}

),

final AS (

    SELECT
        -- Order identifiers
        order_id,
        user_id,
        restaurant_id,
        courier_id,
        promo_code,

        -- Order information
        order_status,
        placed_at,
        delivered_at,

        -- Financial measures
        subtotal_amount,
        delivery_fee,
        discount_amount,
        total_amount,
        total_items_amount,
        refund_amount,

        -- Order item measures
        total_quantity,

        -- Delivery performance
        EXTRACT(EPOCH FROM (delivered_at - placed_at)) / 60.0
            AS delivery_duration_mins,

        total_gps_pings,
        average_speed_kmh,

        -- Payment performance
        total_attempts,
        successful_attempts,
        total_amount_paid,

        -- Customer support
        ticket_id,
        reason AS support_reason,
        support_status,
        support_created

    FROM orders

)

SELECT *
FROM final
