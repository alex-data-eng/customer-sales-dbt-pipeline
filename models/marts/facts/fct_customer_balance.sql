{{
    config(
        materialized='incremental',
        unique_key='customer_id'
    )
}}

with customers as (

    select * from {{ ref('dim_customers') }}

),

orders as (

    select * from {{ ref('dim_orders') }}

    {% if is_incremental() %}
    -- only process orders newer than what we already have
    where purchase_ts > (
        select max(last_order_ts) from {{ this }}
        where last_order_ts is not null
    )
    {% endif %}

),

order_items as (

    select * from {{ ref('stg_order_items') }}

),

payments as (

    select * from {{ ref('stg_payments') }}

),

customer_orders as (

    select
        o.customer_id,
        sum(oi.price)          as total_order_value,
        max(o.purchase_ts)     as last_order_ts
    from orders o
    left join order_items oi
        on o.order_id = oi.order_id
    group by o.customer_id

),

customer_payments as (

    select
        o.customer_id,
        sum(p.payment_value) as total_paid
    from orders o
    left join payments p
        on o.order_id = p.order_id
    group by o.customer_id

),

final as (

    select
        c.customer_id,
        coalesce(co.total_order_value, 0)                                    as total_order_value,
        coalesce(cp.total_paid, 0)                                           as total_paid,
        coalesce(co.total_order_value, 0) - coalesce(cp.total_paid, 0)      as balance,
        co.last_order_ts
    from customers c
    left join customer_orders co
        on c.customer_id = co.customer_id
    left join customer_payments cp
        on c.customer_id = cp.customer_id

)

select * from final