WITH source_data AS (

    SELECT * FROM {{ source('cdebite_data', 'order_items') }}

),

/*
    Transformations
*/

formatted AS (

    SELECT
        order_item_id,
        order_id,
        item_name,
        item_category,
        quantity,
        unit_price,
        line_total,
        created_at,
        _loaded_at
    FROM
        source_data
)

SELECT * FROM formatted

