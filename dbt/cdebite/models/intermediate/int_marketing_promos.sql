SELECT
    campaign_promo_id,
    campaign_name,
    promo_code,
    discount_type,
    discount_value,
    start_date,
    end_date,
    target_city

FROM {{ ref('stg_marketing_campaigns_promos') }}