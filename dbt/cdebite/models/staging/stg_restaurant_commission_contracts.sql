WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'restuarant_commission_contracts') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
       contract_id,
        restaurant_id,
        restaurant_name,
        commission_pct,
        onboarding_fee,
        effective_from,
        effective_to,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

