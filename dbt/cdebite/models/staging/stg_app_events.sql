WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'app_events') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
        event_id,
        session_id,
        user_id,
        order_id,
        restaurant_id,
        event_name,
        event_timestamp,
        ingested_at,
        promo_code,
        device_platform,
        app_version,
        city,
        event_properties
    FROM
        source_data
)

SELECT * FROM formatted

