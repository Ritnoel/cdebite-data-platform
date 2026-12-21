WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'driver_gps_pings') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
        ping_id,
        courier_id,
        order_id,
        ping_timestamp,
        received_at,
        latitude,
        longitude,
        speed_kmh,
        heading_deg,
        accuracy_m,
        courier_status,
        battery_pct
    FROM
        source_data
)

SELECT * FROM formatted

