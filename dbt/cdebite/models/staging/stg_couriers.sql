WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'couriers') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
        courier_id,
        full_name,
        phone_number,
        city,
        vehicle_type,
        created_at,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

