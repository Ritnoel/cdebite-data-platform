WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'courier_shifts_incentives') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
       shift_id,
        courier_id,
        city,
        vehicle_type,
        shift_start_ts,
        shift_end_ts,
        base_hourly_rate,
        peak_bonus_per_order,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

