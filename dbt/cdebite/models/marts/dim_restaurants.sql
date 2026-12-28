
WITH restaurants AS (

    SELECT *
    FROM {{ ref('stg_restaurants') }}

),

final AS (

    SELECT
        restaurant_id,
        restaurant_name,
        cuisine_type,
        city,
        street_address,
        latitude,
        longitude,
        avg_prep_time_mins,
        is_active,
        created_at

    FROM restaurants

)

SELECT *
FROM final
