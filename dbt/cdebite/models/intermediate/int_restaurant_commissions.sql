SELECT
    contract_id,
    restaurant_id,
    commission_pct,
    onboarding_fee,
    effective_from,
    effective_to

FROM {{ ref('stg_restaurant_commission_contracts') }}