CREATE VIEW pns_serialized AS (
    SELECT
        pn_id,
        pn_variant_no,
        (@extschema:cuneiform_serialize@.cun_agg (character_print, sign_no, word_no, 0, NULL, 0, 'sign'::@extschema:cuneiform_sign_properties@.sign_type, indicator_type, phonographic, stem, 'intact'::@extschema:cuneiform_sign_properties@.sign_condition, language, 
            FALSE, FALSE, FALSE, NULL, NULL, capitalized, NULL, NULL, NULL ORDER BY sign_no))[1] AS pn
    FROM
        @extschema:cuneiform_pn_tables@.pn_variants_unnest
        LEFT JOIN @extschema:cuneiform_pn_tables@.pns USING (pn_id)
        LEFT JOIN @extschema:cuneiform_signlist@.sign_variants USING (sign_id)
        LEFT JOIN @extschema:cuneiform_serialize@.characters_code ON characters_code.sign_variant_id = sign_variants.sign_variant_id AND pn_variants_unnest.value_id IS NOT DISTINCT FROM characters_code.value_id
    WHERE
        variant_type = 'default'
    GROUP BY
        pn_id,
        pn_variant_no
);


CREATE VIEW pn_variants_sign_variant_ids AS
SELECT
  pn_id, 
  pn_variant_no,
  sign_meanings,
  sign_variant_ids,
  variant_type
FROM
  @extschema:cuneiform_pn_tables@.pn_variants
  LEFT JOIN LATERAL @extschema:cuneiform_sign_meanings@.sign_variant_ids(sign_meanings, '{default, nondefault}') ON TRUE;


CREATE VIEW pn_variants_suffixed_sign_variant_ids AS
SELECT
  *,
  0 AS suffix_len
FROM
  pn_variants_sign_variant_ids
UNION ALL
SELECT
  pn_id,
  pn_variant_no,
  pn_variants.sign_meanings || pn_variants_suffixes_sign_meanings.sign_meanings AS sign_meanings,
  sign_variant_ids,
  variant_type,
  cardinality(pn_variants_suffixes_sign_meanings.sign_meanings) AS suffix_len
FROM
  @extschema:cuneiform_pn_tables@.pn_variants
  JOIN @extschema:cuneiform_pn_tables@.pn_variants_suffixes_sign_meanings USING (pn_id, pn_variant_no)
  LEFT JOIN LATERAL @extschema:cuneiform_sign_meanings@.sign_variant_ids(pn_variants.sign_meanings || pn_variants_suffixes_sign_meanings.sign_meanings, '{default, nondefault}') ON TRUE;


CREATE TABLE pns_search (
  pn_id integer NOT NULL,
  pn_variant_no integer NOT NULL,
  sign_no integer,
  position @extschema:cuneiform_search@.cun_position,
  word_no integer,
  compound_no integer,
  line_no integer,
  value_id integer,
  sign boolean,
  meaning_id integer,
  form_id integer,
  type @extschema:cuneiform_sign_properties@.sign_type,
  indicator_type @extschema:cuneiform_sign_properties@.indicator_type,
  phonographic boolean
);

CREATE INDEX ON pns_search (pn_id, pn_variant_no);
CREATE INDEX ON pns_search (value_id) WHERE value_id IS NOT NULL;
CREATE INDEX ON pns_search (sign, meaning_id);
CREATE INDEX ON pns_search (sign, form_id);


CREATE OR REPLACE VIEW pns_search_view AS (
SELECT * FROM (
  SELECT 
    pn_id,
    pn_variant_no,
    ordinality-1,
    @extschema:cuneiform_search@.cun_position(
      greatest(ordinality::integer, 0),
      a.pos::integer - 1, 
      row_number() OVER (PARTITION BY pn_id, pn_variant_no, ordinality ORDER BY pos DESC) = 1
      ) AS position,
    word_no,
    0 AS compound_no,
    0 AS line_no,
    NULL AS value_id,
    FALSE AS sign,
    grapheme_id,
    glyph_id,
    'sign'::@extschema:cuneiform_sign_properties@.sign_type,
    indicator_type,
    phonographic
  FROM 
    pn_variants_sign_variant_ids
    LEFT JOIN LATERAL UNNEST(sign_variant_ids, sign_meanings) WITH ORDINALITY _(sign_variant_id) ON TRUE
    LEFT JOIN @extschema:cuneiform_signlist@.sign_variants_composition USING (sign_variant_id)
    LEFT JOIN LATERAL unnest(grapheme_ids, glyph_ids) WITH ORDINALITY a(grapheme_id, glyph_id, pos) ON TRUE
  UNION ALL
  SELECT
    pn_id,
    pn_variant_no,
    ordinality-1,
    @extschema:cuneiform_search@.cun_position(
      greatest(ordinality::integer, 0),
      0, 
      TRUE) AS position,
    word_no,
    0 AS compound_no,
    0 AS line_no,
    value_id,
    TRUE AS sign,
    sign_id,
    sign_variant_id,
    'sign'::@extschema:cuneiform_sign_properties@.sign_type,
    indicator_type,
    phonographic
  FROM 
    pn_variants_sign_variant_ids
    LEFT JOIN LATERAL UNNEST(sign_variant_ids, sign_meanings) WITH ORDINALITY _(sign_variant_id) ON TRUE
  UNION ALL
  SELECT                      -- pseudo first row
    pn_id,
    pn_variant_no,
    NULL AS sign_no,
    @extschema:cuneiform_search@.cun_position(0, 0, TRUE) AS position,
    -1 AS word_no,
    -1 AS compound_no,
    -1 AS line_no,
    NULL AS value_id,
    NULL AS sign,
    NULL AS meaning_id,
    NULL AS form_id,
    NULL AS type,
    NULL AS indicator_type,
    NULL AS phonographic
  FROM 
    @extschema:cuneiform_pn_tables@.pn_variants
  UNION ALL
  SELECT                      -- pseudo final row
    pn_id,
    pn_variant_no,
    NULL AS sign_no,
    @extschema:cuneiform_search@.cun_position(
      greatest(cardinality(sign_meanings)+1, 0),
      0,
      TRUE) AS position,
    (sign_meanings[cardinality(sign_meanings)]).word_no+1 AS word_no,
    1 AS compound_no,
    1 AS line_no,
    NULL AS value_id,
    NULL AS sign,
    NULL AS meaning_id,
    NULL AS form_id,
    NULL AS type,
    NULL AS indicator_type,
    NULL AS phonographic
  FROM 
    @extschema:cuneiform_pn_tables@.pn_variants
  UNION ALL
  SELECT                      -- placeholder row
    pn_id,
    pn_variant_no,
    NULL AS sign_no,
    NULL AS position,
    NULL AS word_no,
    NULL AS compound_no,
    NULL AS line_no,
    NULL AS value_id,
    NULL AS sign_variant_id,
    NULL AS grapheme_id,
    NULL AS glyph_id,
    NULL AS type,
    NULL AS indicator_type,
    NULL AS phonographic
  FROM 
    @extschema:cuneiform_pn_tables@.pn_variants)
  a);


CREATE OR REPLACE FUNCTION pns_search_trigger_fun () 
  RETURNS trigger 
  VOLATILE
  LANGUAGE PLPGSQL
  AS
$BODY$
BEGIN
  DELETE FROM @extschema@.pns_search WHERE pn_id = (OLD).pn_id AND pn_variant_no = (OLD).pn_variant_no;
  INSERT INTO @extschema@.pns_search SELECT * FROM @extschema@.pns_search_view WHERE pn_id = (NEW).pn_id AND pn_variant_no = (NEW).pn_variant_no;
  RETURN NULL;
END;
$BODY$;

CREATE TRIGGER pns_search_trigger
  AFTER UPDATE OR INSERT OR DELETE ON @extschema:cuneiform_pn_tables@.pn_variants
  FOR EACH ROW
  EXECUTE FUNCTION pns_search_trigger_fun();

INSERT INTO pns_search SELECT * FROM pns_search_view;


CREATE OR REPLACE FUNCTION search_pns (
    v_search_term text
  )
  RETURNS TABLE (
    pn_id integer,
    pn_variant_no integer,
    sign_nos integer[]
  )
  LANGUAGE PLPGSQL
  COST 100 
  STABLE 
  ROWS 1000
  AS $BODY$
BEGIN
  RETURN QUERY EXECUTE 
    $$
    SELECT
        pn_id,
        pn_variant_no,
        signs
    FROM 
        ($$ || @extschema:cuneiform_search@.parse_search (v_search_term, 'pns_search', ARRAY['pn_id', 'pn_variant_no'], '@extschema@') || $$) _
    $$;
END;
$BODY$;


CREATE OR REPLACE PROCEDURE edit_pn_variant (v_pn_id integer, v_pn_variant_no integer, v_code text)
    LANGUAGE SQL
BEGIN  ATOMIC

UPDATE @extschema:cuneiform_pn_tables@.pn_variants
  SET sign_meanings = @extschema:cuneiform_parser@.parse_to_sign_meanings(v_code)
  WHERE pn_id = v_pn_id AND pn_variant_no = v_pn_variant_no;

END;


CREATE OR REPLACE PROCEDURE add_pn_variant (v_pn_id integer, v_code text, INOUT v_pn_variant_no integer DEFAULT NULL)
    LANGUAGE SQL
BEGIN ATOMIC

INSERT INTO @extschema:cuneiform_pn_tables@.pn_variants
  SELECT v_pn_id, COALESCE(max(pn_variant_no)+1, 0), @extschema:cuneiform_parser@.parse_to_sign_meanings(v_code) FROM @extschema:cuneiform_pn_tables@.pn_variants WHERE pn_id = v_pn_id
  RETURNING pn_variant_no;

END;


CREATE OR REPLACE PROCEDURE delete_pn_variant (v_pn_id integer, v_pn_variant_no integer)
    LANGUAGE SQL
BEGIN  ATOMIC

DELETE FROM @extschema:cuneiform_pn_tables@.pn_variants WHERE pn_id = v_pn_id AND pn_variant_no = v_pn_variant_no;
UPDATE @extschema:cuneiform_pn_tables@.pn_variants SET pn_variant_no = -(pn_variant_no-1) WHERE pn_id = v_pn_id AND pn_variant_no > v_pn_variant_no;
UPDATE @extschema:cuneiform_pn_tables@.pn_variants SET pn_variant_no = -pn_variant_no WHERE pn_id = v_pn_id AND pn_variant_no < 0;

END;


CREATE OR REPLACE PROCEDURE add_pn (
      v_pn_type @extschema:cuneiform_sign_properties@.pn_type, 
      v_language @extschema:cuneiform_sign_properties@.language,
      v_normal_form text,
      v_code text,
      INOUT v_pn_id integer DEFAULT NULL)
    LANGUAGE PLPGSQL
    AS $BODY$

DECLARE

v_pn_variant_no integer;

BEGIN

INSERT INTO @extschema:cuneiform_pn_tables@.pns VALUES (default, v_pn_type, v_language, v_normal_form) RETURNING pn_id INTO v_pn_id;
CALL @extschema@.add_pn_variant(v_pn_id, v_code, v_pn_variant_no);

END
$BODY$;


CREATE OR REPLACE PROCEDURE merge_pns (v_pn_id_1 integer, v_pn_id_2 integer)
    LANGUAGE SQL
BEGIN ATOMIC

WITH _ AS (
  SELECT  max(pn_variant_no) + 1 AS n FROM pn_variants WHERE pn_id = v_pn_id_1
)
UPDATE pn_variants SET pn_id = v_pn_id_1, pn_variant_no = pn_variant_no+n FROM _ WHERE pn_id = v_pn_id_2;

DELETE FROM pns WHERE pn_id = v_pn_id_2;

END;


CREATE OR REPLACE PROCEDURE merge_suffixed_pns (v_pn_id_1 integer, v_pn_id_2 integer)
    LANGUAGE PLPGSQL
AS $BODY$

DECLARE

v_no_suffixes boolean;
v_pn_variant_no_1 integer;
v_pn_variant_no_2 integer;
v_l integer;

BEGIN

SELECT count(*) = 0 INTO v_no_suffixes FROM @extschema:cuneiform_pn_tables@.pn_variants_suffixes WHERE pn_id = v_pn_id_2;
IF NOT v_no_suffixes THEN
  RAISE EXCEPTION 'PN % already has suffixes.', v_pn_id_2;
END IF;

FOR v_pn_variant_no_1, v_pn_variant_no_2, v_l IN 
  SELECT DISTINCT ON (b.pn_variant_no)
      a.pn_variant_no,
      b.pn_variant_no,
      cardinality(a.sign_meanings)
    FROM
      @extschema:cuneiform_pn_tables@.pn_variants a
      JOIN @extschema:cuneiform_pn_tables@.pn_variants b ON a.pn_id = v_pn_id_1 AND b.pn_id = v_pn_id_2 AND @extschema:cuneiform_sign_meanings@.sign_ids(b.sign_meanings[1:cardinality(a.sign_meanings)]) = @extschema:cuneiform_sign_meanings@.sign_ids(a.sign_meanings)
    -- Descending, because delete_pn_variant renumbers all later variants of v_pn_id_2.
    ORDER BY
      b.pn_variant_no DESC,
      cardinality(a.sign_meanings) DESC
  LOOP

  INSERT INTO @extschema:cuneiform_pn_tables@.pn_variants_suffixes 
  SELECT
    v_pn_id_1,
    v_pn_variant_no_1,
    array_agg(value_id ORDER BY sign_no)
  FROM
    @extschema:cuneiform_pn_tables@.pn_variants_unnest
  WHERE
    pn_id = v_pn_id_2
    AND pn_variant_no = v_pn_variant_no_2
    AND sign_no >= v_l
  GROUP BY
    pn_id,
    pn_variant_no
  ON CONFLICT DO NOTHING;

  CALL @extschema@.delete_pn_variant(v_pn_id_2, v_pn_variant_no_2);

END LOOP;

CALL @extschema@.merge_pns(v_pn_id_1, v_pn_id_2);

END;
$BODY$;


CREATE OR REPLACE PROCEDURE add_suffix (v_pn_id integer, v_pn_variant_no integer, suffix text)
    LANGUAGE SQL
BEGIN ATOMIC

INSERT INTO @extschema:cuneiform_pn_tables@.pn_variants_suffixes
SELECT
  v_pn_id,
  v_pn_variant_no,
  CASE WHEN bool_and(value_id IS NOT NULL) THEN
    array_agg(value_id ORDER BY n)
  ELSE
    NULL
  END
FROM
  UNNEST(regexp_split_to_array(suffix, '-')) WITH ORDINALITY AS _(value, n)
  LEFT JOIN @extschema:cuneiform_signlist@.value_variants USING (value);

END;