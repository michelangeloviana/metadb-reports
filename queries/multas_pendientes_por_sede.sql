--metadb:function multas_pendientes_por_sede

DROP FUNCTION IF EXISTS multas_pendientes_por_sede(date, date, text);

CREATE FUNCTION multas_pendientes_por_sede(
    start_date date DEFAULT '2020-01-01',
    end_date date DEFAULT CURRENT_DATE,
    biblioteca text DEFAULT NULL
)
RETURNS TABLE (
    sede text,
    usuario text,
    codigo_usuario text,
    categoria_usuario text,
    tipo_multa text,
    descripcion text,
    barcode_ejemplar text,
    fecha_generacion date,
    valor_original numeric,
    valor_pendiente numeric,
    estado text
)
LANGUAGE SQL
STABLE
PARALLEL SAFE
AS $function$

SELECT
    COALESCE(o.owner, 'Sin sede')::text AS sede,

    CONCAT_WS(
        ' ',
        u.data #>> '{personal,firstName}',
        u.data #>> '{personal,middleName}',
        u.data #>> '{personal,lastName}'
    )::text AS usuario,

    u.barcode::text AS codigo_usuario,

    COALESCE(g.desc, 'Sin categoría')::text
        AS categoria_usuario,

    COALESCE(a.fee_fine_type, 'Sin tipo')::text
        AS tipo_multa,

    COALESCE(a.title, '')::text AS descripcion,

    a.barcode::text AS barcode_ejemplar,

    a.date_created::date AS fecha_generacion,

    a.amount::numeric AS valor_original,

    a.remaining::numeric AS valor_pendiente,

    COALESCE(a.data->>'status', 'Open')::text AS estado

FROM feesfines_accounts a

LEFT JOIN feesfines_owners o
    ON o.id = a.owner_id

LEFT JOIN user_users u
    ON u.id = a.user_id

LEFT JOIN user_groups g
    ON g.id = u.patron_group

WHERE
    COALESCE(a.remaining, 0) > 0

    AND a.date_created >= start_date

    AND a.date_created < end_date + INTERVAL '1 day'

    AND (
        biblioteca IS NULL
        OR biblioteca = ''
        OR o.owner ILIKE biblioteca
    )

ORDER BY
    o.owner,
    u.barcode,
    a.date_created;

$function$;
