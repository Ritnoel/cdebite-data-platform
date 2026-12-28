SELECT 
    order_id, courier_id, 
    count(ping_id) as total_gps_pings, 
    round(avg(speed_kmh),2) as average_speed_kmh
FROM {{ref('stg_driver_gps_pings')}} 
group by order_id, courier_id