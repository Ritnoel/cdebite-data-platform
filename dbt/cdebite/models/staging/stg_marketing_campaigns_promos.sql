WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'marketing_campaigns_promos') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
       campaign_promo_id,
        campaign_name,
        promo_code,
        discount_type,
        discount_value,
        min_order_subtotal,
        start_date,
        end_date,
        target_city,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

