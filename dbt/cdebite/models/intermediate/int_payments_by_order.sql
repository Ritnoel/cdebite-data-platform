SELECT order_id, COUNT(payment_id) AS total_attempts,
    SUM(
        CASE
            WHEN payment_status = 'succeeded' THEN 1
            ELSE 0
        END
    ) AS successful_attempts,

    SUM(
        CASE
            WHEN payment_status = 'succeeded' THEN amount
            ELSE 0
        END
    ) AS total_amount_paid
from {{ref('stg_payments')}} 
GROUP BY order_id