-- Review stored procedures and functions

CREATE OR REPLACE PROCEDURE public.create_review(
    IN p_member_id INT,
    IN p_product_id INT,
    IN p_rating INT,
    IN p_review_text TEXT
)
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    IF p_product_id IS NULL THEN
        RAISE EXCEPTION 'Product ID is required.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.product p WHERE p.id = p_product_id) THEN
        RAISE EXCEPTION 'Product not found.';
    END IF;

    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5.';
    END IF;

    IF p_review_text IS NULL OR TRIM(p_review_text) = '' THEN
        RAISE EXCEPTION 'Review text cannot be empty.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.sale_order so
        JOIN public.sale_order_item soi ON so.id = soi.sale_order_id
        WHERE so.member_id = p_member_id
          AND soi.product_id = p_product_id
          AND so.status = 'COMPLETED'
    ) THEN
        RAISE EXCEPTION 'You can only review products from completed orders.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.review r
        WHERE r.member_id = p_member_id AND r.product_id = p_product_id
    ) THEN
        RAISE EXCEPTION 'You have already reviewed this product.';
    END IF;

    INSERT INTO public.review (member_id, product_id, rating, review_text)
    VALUES (p_member_id, p_product_id, p_rating, TRIM(p_review_text));
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION public.get_reviews(IN p_member_id INT)
RETURNS TABLE (
    id INT,
    product_id INT,
    product_name VARCHAR(255),
    rating INT,
    review_text TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE,
    updated_at TIMESTAMP WITHOUT TIME ZONE
)
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    RETURN QUERY
    SELECT r.id, r.product_id, p.name, r.rating, r.review_text, r.created_at, r.updated_at
    FROM public.review r
    JOIN public.product p ON r.product_id = p.id
    WHERE r.member_id = p_member_id
    ORDER BY r.updated_at DESC, r.id DESC;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE PROCEDURE public.update_review(
    IN p_member_id INT,
    IN p_review_id INT,
    IN p_rating INT,
    IN p_review_text TEXT
)
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5.';
    END IF;

    IF p_review_text IS NULL OR TRIM(p_review_text) = '' THEN
        RAISE EXCEPTION 'Review text cannot be empty.';
    END IF;

    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.review r WHERE r.id = p_review_id) THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;

    UPDATE public.review
    SET rating = p_rating,
        review_text = TRIM(p_review_text),
        updated_at = NOW()
    WHERE id = p_review_id AND member_id = p_member_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'You can only update your own reviews.';
    END IF;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE PROCEDURE public.delete_review(
    IN p_member_id INT,
    IN p_review_id INT
)
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.review r WHERE r.id = p_review_id) THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;

    DELETE FROM public.review
    WHERE id = p_review_id AND member_id = p_member_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'You can only delete your own reviews.';
    END IF;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION public.get_product_reviews(IN p_product_id INT)
RETURNS TABLE (
    id INT,
    member_id INT,
    username VARCHAR,
    rating INT,
    review_text TEXT,
    updated_at TIMESTAMP
)
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.product p WHERE p.id = p_product_id) THEN
        RAISE EXCEPTION 'Product not found.';
    END IF;

    RETURN QUERY
    SELECT r.id, r.member_id, m.username, r.rating, r.review_text, r.updated_at
    FROM public.review r
    JOIN public.member m ON m.id = r.member_id
    WHERE r.product_id = p_product_id
    ORDER BY r.updated_at DESC, r.id DESC;
END;
$$ LANGUAGE plpgsql;


-- Comment stored procedures and functions

CREATE OR REPLACE PROCEDURE public.create_comment(
    IN p_member_id INT,
    IN p_review_id INT,
    IN p_parent_id INT,
    IN p_text TEXT
)
AS $$
DECLARE
    v_author_id INT;
    v_parent_author_id INT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.';
    END IF;

    IF p_text IS NULL OR TRIM(p_text) = '' THEN
        RAISE EXCEPTION 'Comment cannot be empty.';
    END IF;

    SELECT r.member_id INTO v_author_id
    FROM public.review r
    WHERE r.id = p_review_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;

    IF p_parent_id IS NULL THEN
        IF v_author_id = p_member_id THEN
            RAISE EXCEPTION 'You can only reply to other members on your review.';
        END IF;
    ELSE
        SELECT c.member_id INTO v_parent_author_id
        FROM public.comment c
        WHERE c.id = p_parent_id
          AND c.review_id = p_review_id
          AND c.is_deleted = FALSE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Choose an active comment on this review.';
        END IF;

        IF v_author_id = p_member_id AND v_parent_author_id = p_member_id THEN
            RAISE EXCEPTION 'You can only reply to other members on your review.';
        END IF;
    END IF;

    INSERT INTO public.comment (review_id, member_id, parent_comment_id, comment_text)
    VALUES (p_review_id, p_member_id, p_parent_id, TRIM(p_text));
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION public.get_comments(IN p_review_id INT)
RETURNS TABLE (
    id INT,
    review_id INT,
    parent_comment_id INT,
    member_id INT,
    username VARCHAR,
    comment_text TEXT,
    is_deleted BOOLEAN,
    created_at TIMESTAMP
)
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM public.review r WHERE r.id = p_review_id) THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;

    RETURN QUERY
    SELECT c.id, c.review_id, c.parent_comment_id, c.member_id,
           m.username, c.comment_text, c.is_deleted, c.created_at
    FROM public.comment c
    JOIN public.member m ON c.member_id = m.id
    WHERE c.review_id = p_review_id
    ORDER BY c.created_at ASC, c.id ASC;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE PROCEDURE public.delete_comment(
    IN p_member_id INT,
    IN p_comment_id INT
)
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM public.comment c
        WHERE c.id = p_comment_id
          AND c.member_id = p_member_id
          AND c.is_deleted = FALSE
    ) THEN
        RAISE EXCEPTION 'You can only delete your own active comments.';
    END IF;

    IF EXISTS (SELECT 1 FROM public.comment c WHERE c.parent_comment_id = p_comment_id) THEN
        UPDATE public.comment
        SET comment_text = '[deleted]',
            is_deleted = TRUE
        WHERE id = p_comment_id
          AND member_id = p_member_id
          AND is_deleted = FALSE;
    ELSE
        DELETE FROM public.comment
        WHERE id = p_comment_id
          AND member_id = p_member_id
          AND is_deleted = FALSE;
    END IF;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Comment already removed.';
    END IF;
END;
$$ LANGUAGE plpgsql;


-- Admin dashboard summary function

CREATE OR REPLACE FUNCTION public.get_sale_order_summary(
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL,
    p_product_type TEXT DEFAULT NULL,
    p_gender TEXT DEFAULT NULL,
    p_status TEXT DEFAULT NULL,
    p_age_group TEXT DEFAULT NULL,
    p_group_by TEXT DEFAULT 'detail',
    p_sort_by TEXT DEFAULT 'latest',
    p_min_total NUMERIC DEFAULT NULL
)
RETURNS TABLE (
    group_name TEXT,
    order_id INT,
    latest_date TIMESTAMP,
    customer VARCHAR,
    gender CHAR,
    product_name VARCHAR,
    category VARCHAR,
    unit_price NUMERIC,
    status VARCHAR,
    order_count BIGINT,
    customer_count BIGINT,
    quantity NUMERIC,
    amount NUMERIC,
    average_order NUMERIC
)
AS $$
BEGIN
    IF p_start_date > p_end_date THEN
        RAISE EXCEPTION 'Start date must be on or before end date.';
    END IF;

    IF p_group_by IS NULL OR p_group_by NOT IN ('detail', 'product', 'category', 'member', 'age_group', 'totals') THEN
        RAISE EXCEPTION 'Invalid grouping.';
    END IF;

    IF p_sort_by IS NULL OR p_sort_by NOT IN ('latest', 'amount', 'orders', 'quantity')
       OR (p_group_by = 'detail' AND p_sort_by = 'orders') THEN
        RAISE EXCEPTION 'Invalid sort for this grouping.';
    END IF;

    IF p_gender NOT IN ('M', 'F')
       OR p_status NOT IN ('COMPLETED', 'PACKING', 'CANCELLED')
       OR p_age_group NOT IN ('Under 25', '25-34', '35-44', '45+') THEN
        RAISE EXCEPTION 'Invalid gender, status or age group.';
    END IF;

    IF p_min_total < 0
       OR (p_min_total IS NOT NULL AND p_group_by IN ('detail', 'totals')) THEN
        RAISE EXCEPTION 'Minimum total must be nonnegative and used only for groups.';
    END IF;

    IF p_group_by = 'detail' THEN
        RETURN QUERY
        SELECT
            NULL::TEXT,
            so.id,
            so.order_datetime,
            m.username,
            m.gender,
            p.name,
            p.product_type,
            p.unit_price,
            so.status,
            1::BIGINT,
            1::BIGINT,
            soi.quantity,
            soi.quantity * p.unit_price,
            ROUND(soi.quantity * p.unit_price, 2)
        FROM (
            SELECT
                a.id, a.username, a.gender,
                CASE
                    WHEN a.age_years < 25 THEN 'Under 25'
                    WHEN a.age_years < 35 THEN '25-34'
                    WHEN a.age_years < 45 THEN '35-44'
                    ELSE '45+'
                END AS age_band
            FROM (
                SELECT
                    b.id, b.username, b.gender,
                    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM b.dob)
                    - CASE
                        WHEN EXTRACT(MONTH FROM CURRENT_DATE) < EXTRACT(MONTH FROM b.dob)
                          OR (EXTRACT(MONTH FROM CURRENT_DATE) = EXTRACT(MONTH FROM b.dob)
                              AND EXTRACT(DAY FROM CURRENT_DATE) < EXTRACT(DAY FROM b.dob))
                        THEN 1 ELSE 0
                      END AS age_years
                FROM public.member b
            ) a
        ) m
        JOIN public.sale_order so ON so.member_id = m.id
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        JOIN public.product p ON p.id = soi.product_id
        WHERE (p_start_date IS NULL OR so.order_datetime >= p_start_date)
          AND (p_end_date IS NULL OR so.order_datetime < p_end_date + 1)
          AND (p_product_type IS NULL OR p.product_type = p_product_type)
          AND (p_gender IS NULL OR m.gender = p_gender)
          AND (p_status IS NULL OR so.status = p_status)
          AND (p_age_group IS NULL OR m.age_band = p_age_group)
        ORDER BY
            CASE WHEN p_sort_by = 'latest' THEN so.order_datetime END DESC,
            CASE WHEN p_sort_by = 'amount' THEN soi.quantity * p.unit_price END DESC,
            CASE WHEN p_sort_by = 'quantity' THEN soi.quantity END DESC,
            so.id DESC, soi.id ASC;

    ELSIF p_group_by = 'totals' THEN
        RETURN QUERY
        SELECT
            NULL::TEXT,
            NULL::INT,
            MAX(so.order_datetime),
            NULL::VARCHAR,
            NULL::CHAR,
            NULL::VARCHAR,
            NULL::VARCHAR,
            NULL::NUMERIC,
            NULL::VARCHAR,
            COUNT(DISTINCT so.id),
            COUNT(DISTINCT m.id),
            SUM(soi.quantity),
            SUM(soi.quantity * p.unit_price),
            ROUND(SUM(soi.quantity * p.unit_price) / COUNT(DISTINCT so.id), 2)
        FROM (
            SELECT
                a.id, a.gender,
                CASE
                    WHEN a.age_years < 25 THEN 'Under 25'
                    WHEN a.age_years < 35 THEN '25-34'
                    WHEN a.age_years < 45 THEN '35-44'
                    ELSE '45+'
                END AS age_band
            FROM (
                SELECT
                    b.id, b.gender,
                    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM b.dob)
                    - CASE
                        WHEN EXTRACT(MONTH FROM CURRENT_DATE) < EXTRACT(MONTH FROM b.dob)
                          OR (EXTRACT(MONTH FROM CURRENT_DATE) = EXTRACT(MONTH FROM b.dob)
                              AND EXTRACT(DAY FROM CURRENT_DATE) < EXTRACT(DAY FROM b.dob))
                        THEN 1 ELSE 0
                      END AS age_years
                FROM public.member b
            ) a
        ) m
        JOIN public.sale_order so ON so.member_id = m.id
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        JOIN public.product p ON p.id = soi.product_id
        WHERE (p_start_date IS NULL OR so.order_datetime >= p_start_date)
          AND (p_end_date IS NULL OR so.order_datetime < p_end_date + 1)
          AND (p_product_type IS NULL OR p.product_type = p_product_type)
          AND (p_gender IS NULL OR m.gender = p_gender)
          AND (p_status IS NULL OR so.status = p_status)
          AND (p_age_group IS NULL OR m.age_band = p_age_group)
        HAVING COUNT(DISTINCT so.id) > 0;

    ELSIF p_group_by = 'member' THEN
        RETURN QUERY
        SELECT
            m.username::TEXT,
            NULL::INT,
            MAX(so.order_datetime),
            NULL::VARCHAR,
            NULL::CHAR,
            NULL::VARCHAR,
            NULL::VARCHAR,
            NULL::NUMERIC,
            NULL::VARCHAR,
            COUNT(DISTINCT so.id),
            COUNT(DISTINCT m.id),
            SUM(soi.quantity),
            SUM(soi.quantity * p.unit_price),
            ROUND(SUM(soi.quantity * p.unit_price) / COUNT(DISTINCT so.id), 2)
        FROM (
            SELECT
                a.id, a.username, a.gender,
                CASE
                    WHEN a.age_years < 25 THEN 'Under 25'
                    WHEN a.age_years < 35 THEN '25-34'
                    WHEN a.age_years < 45 THEN '35-44'
                    ELSE '45+'
                END AS age_band
            FROM (
                SELECT
                    b.id, b.username, b.gender,
                    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM b.dob)
                    - CASE
                        WHEN EXTRACT(MONTH FROM CURRENT_DATE) < EXTRACT(MONTH FROM b.dob)
                          OR (EXTRACT(MONTH FROM CURRENT_DATE) = EXTRACT(MONTH FROM b.dob)
                              AND EXTRACT(DAY FROM CURRENT_DATE) < EXTRACT(DAY FROM b.dob))
                        THEN 1 ELSE 0
                      END AS age_years
                FROM public.member b
            ) a
        ) m
        JOIN public.sale_order so ON so.member_id = m.id
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        JOIN public.product p ON p.id = soi.product_id
        WHERE (p_start_date IS NULL OR so.order_datetime >= p_start_date)
          AND (p_end_date IS NULL OR so.order_datetime < p_end_date + 1)
          AND (p_product_type IS NULL OR p.product_type = p_product_type)
          AND (p_gender IS NULL OR m.gender = p_gender)
          AND (p_status IS NULL OR so.status = p_status)
          AND (p_age_group IS NULL OR m.age_band = p_age_group)
        GROUP BY m.id, m.username
        HAVING p_min_total IS NULL OR SUM(soi.quantity * p.unit_price) >= p_min_total
        ORDER BY
            CASE WHEN p_sort_by = 'latest' THEN MAX(so.order_datetime) END DESC,
            CASE WHEN p_sort_by = 'amount' THEN SUM(soi.quantity * p.unit_price) END DESC,
            CASE WHEN p_sort_by = 'orders' THEN COUNT(DISTINCT so.id) END DESC,
            CASE WHEN p_sort_by = 'quantity' THEN SUM(soi.quantity) END DESC,
            m.username ASC, m.id ASC;

    ELSIF p_group_by = 'product' THEN
        RETURN QUERY
        SELECT
            p.name::TEXT,
            NULL::INT,
            MAX(so.order_datetime),
            NULL::VARCHAR,
            NULL::CHAR,
            NULL::VARCHAR,
            NULL::VARCHAR,
            NULL::NUMERIC,
            NULL::VARCHAR,
            COUNT(DISTINCT so.id),
            COUNT(DISTINCT m.id),
            SUM(soi.quantity),
            SUM(soi.quantity * p.unit_price),
            ROUND(SUM(soi.quantity * p.unit_price) / COUNT(DISTINCT so.id), 2)
        FROM (
            SELECT
                a.id, a.gender,
                CASE
                    WHEN a.age_years < 25 THEN 'Under 25'
                    WHEN a.age_years < 35 THEN '25-34'
                    WHEN a.age_years < 45 THEN '35-44'
                    ELSE '45+'
                END AS age_band
            FROM (
                SELECT
                    b.id, b.gender,
                    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM b.dob)
                    - CASE
                        WHEN EXTRACT(MONTH FROM CURRENT_DATE) < EXTRACT(MONTH FROM b.dob)
                          OR (EXTRACT(MONTH FROM CURRENT_DATE) = EXTRACT(MONTH FROM b.dob)
                              AND EXTRACT(DAY FROM CURRENT_DATE) < EXTRACT(DAY FROM b.dob))
                        THEN 1 ELSE 0
                      END AS age_years
                FROM public.member b
            ) a
        ) m
        JOIN public.sale_order so ON so.member_id = m.id
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        JOIN public.product p ON p.id = soi.product_id
        WHERE (p_start_date IS NULL OR so.order_datetime >= p_start_date)
          AND (p_end_date IS NULL OR so.order_datetime < p_end_date + 1)
          AND (p_product_type IS NULL OR p.product_type = p_product_type)
          AND (p_gender IS NULL OR m.gender = p_gender)
          AND (p_status IS NULL OR so.status = p_status)
          AND (p_age_group IS NULL OR m.age_band = p_age_group)
        GROUP BY p.id, p.name
        HAVING p_min_total IS NULL OR SUM(soi.quantity * p.unit_price) >= p_min_total
        ORDER BY
            CASE WHEN p_sort_by = 'latest' THEN MAX(so.order_datetime) END DESC,
            CASE WHEN p_sort_by = 'amount' THEN SUM(soi.quantity * p.unit_price) END DESC,
            CASE WHEN p_sort_by = 'orders' THEN COUNT(DISTINCT so.id) END DESC,
            CASE WHEN p_sort_by = 'quantity' THEN SUM(soi.quantity) END DESC,
            p.name ASC, p.id ASC;

    ELSIF p_group_by = 'category' THEN
        RETURN QUERY
        SELECT
            p.product_type::TEXT,
            NULL::INT,
            MAX(so.order_datetime),
            NULL::VARCHAR,
            NULL::CHAR,
            NULL::VARCHAR,
            NULL::VARCHAR,
            NULL::NUMERIC,
            NULL::VARCHAR,
            COUNT(DISTINCT so.id),
            COUNT(DISTINCT m.id),
            SUM(soi.quantity),
            SUM(soi.quantity * p.unit_price),
            ROUND(SUM(soi.quantity * p.unit_price) / COUNT(DISTINCT so.id), 2)
        FROM (
            SELECT
                a.id, a.gender,
                CASE
                    WHEN a.age_years < 25 THEN 'Under 25'
                    WHEN a.age_years < 35 THEN '25-34'
                    WHEN a.age_years < 45 THEN '35-44'
                    ELSE '45+'
                END AS age_band
            FROM (
                SELECT
                    b.id, b.gender,
                    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM b.dob)
                    - CASE
                        WHEN EXTRACT(MONTH FROM CURRENT_DATE) < EXTRACT(MONTH FROM b.dob)
                          OR (EXTRACT(MONTH FROM CURRENT_DATE) = EXTRACT(MONTH FROM b.dob)
                              AND EXTRACT(DAY FROM CURRENT_DATE) < EXTRACT(DAY FROM b.dob))
                        THEN 1 ELSE 0
                      END AS age_years
                FROM public.member b
            ) a
        ) m
        JOIN public.sale_order so ON so.member_id = m.id
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        JOIN public.product p ON p.id = soi.product_id
        WHERE (p_start_date IS NULL OR so.order_datetime >= p_start_date)
          AND (p_end_date IS NULL OR so.order_datetime < p_end_date + 1)
          AND (p_product_type IS NULL OR p.product_type = p_product_type)
          AND (p_gender IS NULL OR m.gender = p_gender)
          AND (p_status IS NULL OR so.status = p_status)
          AND (p_age_group IS NULL OR m.age_band = p_age_group)
        GROUP BY p.product_type
        HAVING p_min_total IS NULL OR SUM(soi.quantity * p.unit_price) >= p_min_total
        ORDER BY
            CASE WHEN p_sort_by = 'latest' THEN MAX(so.order_datetime) END DESC,
            CASE WHEN p_sort_by = 'amount' THEN SUM(soi.quantity * p.unit_price) END DESC,
            CASE WHEN p_sort_by = 'orders' THEN COUNT(DISTINCT so.id) END DESC,
            CASE WHEN p_sort_by = 'quantity' THEN SUM(soi.quantity) END DESC,
            p.product_type ASC;

    ELSIF p_group_by = 'age_group' THEN
        RETURN QUERY
        SELECT
            m.age_band::TEXT,
            NULL::INT,
            MAX(so.order_datetime),
            NULL::VARCHAR,
            NULL::CHAR,
            NULL::VARCHAR,
            NULL::VARCHAR,
            NULL::NUMERIC,
            NULL::VARCHAR,
            COUNT(DISTINCT so.id),
            COUNT(DISTINCT m.id),
            SUM(soi.quantity),
            SUM(soi.quantity * p.unit_price),
            ROUND(SUM(soi.quantity * p.unit_price) / COUNT(DISTINCT so.id), 2)
        FROM (
            SELECT
                a.id, a.gender,
                CASE
                    WHEN a.age_years < 25 THEN 'Under 25'
                    WHEN a.age_years < 35 THEN '25-34'
                    WHEN a.age_years < 45 THEN '35-44'
                    ELSE '45+'
                END AS age_band
            FROM (
                SELECT
                    b.id, b.gender,
                    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM b.dob)
                    - CASE
                        WHEN EXTRACT(MONTH FROM CURRENT_DATE) < EXTRACT(MONTH FROM b.dob)
                          OR (EXTRACT(MONTH FROM CURRENT_DATE) = EXTRACT(MONTH FROM b.dob)
                              AND EXTRACT(DAY FROM CURRENT_DATE) < EXTRACT(DAY FROM b.dob))
                        THEN 1 ELSE 0
                      END AS age_years
                FROM public.member b
            ) a
        ) m
        JOIN public.sale_order so ON so.member_id = m.id
        JOIN public.sale_order_item soi ON soi.sale_order_id = so.id
        JOIN public.product p ON p.id = soi.product_id
        WHERE (p_start_date IS NULL OR so.order_datetime >= p_start_date)
          AND (p_end_date IS NULL OR so.order_datetime < p_end_date + 1)
          AND (p_product_type IS NULL OR p.product_type = p_product_type)
          AND (p_gender IS NULL OR m.gender = p_gender)
          AND (p_status IS NULL OR so.status = p_status)
          AND (p_age_group IS NULL OR m.age_band = p_age_group)
        GROUP BY m.age_band
        HAVING p_min_total IS NULL OR SUM(soi.quantity * p.unit_price) >= p_min_total
        ORDER BY
            CASE WHEN p_sort_by = 'latest' THEN MAX(so.order_datetime) END DESC,
            CASE WHEN p_sort_by = 'amount' THEN SUM(soi.quantity * p.unit_price) END DESC,
            CASE WHEN p_sort_by = 'orders' THEN COUNT(DISTINCT so.id) END DESC,
            CASE WHEN p_sort_by = 'quantity' THEN SUM(soi.quantity) END DESC,
            m.age_band ASC;
    END IF;
END;
$$ LANGUAGE plpgsql;
