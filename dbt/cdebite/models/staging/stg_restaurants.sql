WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'restaurants') }}

),

/*
    Transformations
*/

formatted AS (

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
        created_at,
        updated_at,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

