-- Review stored procedures and functions

CREATE OR REPLACE PROCEDURE public.create_review(
    IN p_member_id INT,
    IN p_product_id INT,
    IN p_rating INT,
    IN p_review_text TEXT
)
AS $$
BEGIN
    IF p_product_id IS NULL THEN
        RAISE EXCEPTION 'Product ID is required.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.product WHERE id = p_product_id) THEN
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
        FROM public.review
        WHERE member_id = p_member_id AND product_id = p_product_id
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
    IF p_rating IS NULL OR p_rating < 1 OR p_rating > 5 THEN
        RAISE EXCEPTION 'Rating must be between 1 and 5.';
    END IF;

    IF p_review_text IS NULL OR TRIM(p_review_text) = '' THEN
        RAISE EXCEPTION 'Review text cannot be empty.';
    END IF;

    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.review WHERE id = p_review_id) THEN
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
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.review WHERE id = p_review_id) THEN
        RAISE EXCEPTION 'Review not found.';
    END IF;

    DELETE FROM public.review
    WHERE id = p_review_id AND member_id = p_member_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'You can only delete your own reviews.';
    END IF;
END;
$$ LANGUAGE plpgsql;
