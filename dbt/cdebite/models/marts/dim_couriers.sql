
WITH couriers AS (

    SELECT *
    FROM {{ ref('stg_couriers') }}

),

final AS (

    SELECT
        courier_id,
        full_name,
        phone_number,
        city,
        vehicle_type,
        created_at

    FROM couriers

)

SELECT *
FROM final
