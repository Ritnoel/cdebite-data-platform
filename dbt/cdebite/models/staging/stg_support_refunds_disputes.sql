WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'support_refunds_disputes') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
        ticket_id,
        order_id,
        reason,
        refund_amount,
        status,
        created_at,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

