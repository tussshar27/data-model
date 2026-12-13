Q. A customer moves to a new city and the business wants the history. Implement SCD type 2.
I maintain a dimension table with start_date, end_date and is_current columns. 
Whenever an incoming record has a changed attribute, I compare it with the current target record. 
If a change is detected, I expire the existing record by updating its end_date and current flag, and insert a new record with the updated attribute values. 
This preserves historical information while maintaining the latest customer information.


MERGE INTO dim_customer AS target

USING (

    -- CASE 1: Existing customer whose city has changed
    -- Generate UPDATE instruction to expire old record

    SELECT
        s.customer_id,
        s.customer_name,
        s.city,
        s.effective_date,
        'UPDATE' AS action

    FROM source_customer s

    INNER JOIN dim_customer t
        ON s.customer_id = t.customer_id
       AND t.is_current = 'Y'

    WHERE NOT (s.city <=> t.city)


    UNION ALL


    -- CASE 2: Existing customer whose city has changed
    -- Generate INSERT instruction for new record

    SELECT
        s.customer_id,
        s.customer_name,
        s.city,
        s.effective_date,
        'INSERT' AS action

    FROM source_customer s

    INNER JOIN dim_customer t
        ON s.customer_id = t.customer_id
       AND t.is_current = 'Y'

    WHERE NOT (s.city <=> t.city)


    UNION ALL


    -- CASE 3: Completely new customers
    -- Generate INSERT instruction

    SELECT
        s.customer_id,
        s.customer_name,
        s.city,
        s.effective_date,
        'INSERT' AS action

    FROM source_customer s

    LEFT ANTI JOIN dim_customer t
        ON s.customer_id = t.customer_id


) AS source


-- Match only UPDATE instructions with existing current records

ON target.customer_id = source.customer_id
AND target.is_current = 'Y'
AND source.action = 'UPDATE'


-- Expire the existing record

WHEN MATCHED AND source.action = 'UPDATE'

THEN UPDATE SET

    target.end_date = DATE_SUB(source.effective_date, 1),
    target.is_current = 'N'


-- Insert new records (both changed and completely new customers)

WHEN NOT MATCHED AND source.action = 'INSERT'

THEN INSERT (

    customer_id,
    customer_name,
    city,
    start_date,
    end_date,
    is_current

)

VALUES (

    source.customer_id,
    source.customer_name,
    source.city,
    source.effective_date,
    DATE '9999-12-31',
    'Y'

);
