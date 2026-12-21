WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'users') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
        user_id,
        full_name,
        email,
        phone_number,
        city,
        signup_at,
        account_status,
        updated_at,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

