WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'payments') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
        payment_id,
        order_id,
        payment_method,
        payment_status,
        amount,
        currency,
        provider_txn_ref,
        attempt_number,
        created_at,
        updated_at,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

