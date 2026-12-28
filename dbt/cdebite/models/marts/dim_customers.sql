
WITH customers AS (

    SELECT *
    FROM {{ ref('stg_users') }}

),

final AS (

    SELECT
        user_id,
        full_name,
        email,
        phone_number,
        city,
        signup_at,
        account_status

    FROM customers

)

SELECT *
FROM final
