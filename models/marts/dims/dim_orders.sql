with orders as (

    select * from {{ ref('stg_orders') }}

),

final as (

    select
        order_id,
        customer_id,
        purchase_ts,
        order_status

    from orders

)

select * from final