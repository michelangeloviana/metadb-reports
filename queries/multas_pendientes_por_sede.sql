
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
        u.personal->>'firstName',
        u.personal->>'middleName',
        u.personal->>'lastName'
    )::text AS usuario,

    u.barcode::text AS codigo_usuario,

    COALESCE(g.desc, 'Sin categoría')::text
        AS categoria_usuario,

    COALESCE(ff."feeFineType", 'Sin tipo')::text
        AS tipo_multa,

    COALESCE(a.title, '')::text AS descripcion,

    a.barcode::text AS barcode_ejemplar,

    a."dateCreated"::date AS fecha_generacion,

    a.amount::numeric AS valor_original,

    a.remaining::numeric AS valor_pendiente,

    COALESCE(a."paymentStatus", a.status)::text AS estado

FROM accounts a

LEFT JOIN owners o
    ON o.id = a."ownerId"

LEFT JOIN feefines ff
    ON ff.id = a."feeFineId"

LEFT JOIN users u
    ON u.id = a."userId"

LEFT JOIN usergroups g
    ON g.id = u."patronGroup"

WHERE
    a.remaining > 0

    AND a."dateCreated"::date
        BETWEEN start_date AND end_date

    AND (
        biblioteca IS NULL
        OR biblioteca = ''
        OR o.owner ILIKE biblioteca
    )

ORDER BY
    o.owner,
    u.barcode,
    a."dateCreated";

$function$;
