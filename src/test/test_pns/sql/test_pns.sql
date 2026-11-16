CREATE OR REPLACE FUNCTION test_pns_basic ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\ti3-ni', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 0, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'a-ni');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\ti3-ni') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'ni-ni');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tni-ni') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'i3');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tni-ni') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'a-ni-e');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tni-ni') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;


CREATE OR REPLACE FUNCTION test_replace_composites ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\tensi2-a-diri', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 0, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'PA.TE-diri-si-A');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tPA.TE-diri-si-A') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;


CREATE OR REPLACE FUNCTION test_replace_inversion ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\tsi:a', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 0, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'diri');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tsi:a') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'sig9-a');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tsig9:a') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;

CREATE OR REPLACE FUNCTION test_replace_ligature ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\tsi+a', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 0, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'diri');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tsi+a') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'sig9-a');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tsig9+a') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;

CREATE OR REPLACE FUNCTION test_replace_word ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\te-si--&a', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 0, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'e-diri');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\te-diri') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'e-si--&a');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\te-si--&a') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;

CREATE OR REPLACE FUNCTION test_replace_conditions ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\t⸢ensi2⸣-‹a›-«diri»', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 0, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'pa-te-si-A.SI.A');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\t⸢pa-te-si⸣-‹A›.«SI.A»') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'pa-te-diri-SI.A');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\t⸢pa-te-si⸣-‹A›.«SI.A»') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'ensi2-A.SI.A');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\t⸢ensi2⸣-‹A›.«SI.A»') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;

CREATE OR REPLACE FUNCTION test_replace_multiword ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\ta i3-ni a', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 1, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'ni-ni');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\ta ni-ni a') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;

CREATE OR REPLACE FUNCTION test_replace_newline ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\ta si-/a', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 1, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'diri');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\ta / diri') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;

CREATE OR REPLACE FUNCTION test_replace_multiline ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
CALL @extschema:cuneiform_parser@.parse(E'1\tsi-\n2\ta a', -1, '@extschema:cuneiform_corpus@');
INSERT INTO @extschema:cuneiform_corpus_pns@.compounds_pns VALUES (-1, 0, -1, 0);
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'diri');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tsi-\n2\ta a') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
UPDATE @extschema:cuneiform_corpus_pns@.compounds_pns SET compound_no = 1 WHERE transliteration_id = -1;
CALL @extschema:cuneiform_pns@.edit_pn_variant(-1, 0, 'A');
CALL @extschema:cuneiform_corpus_pns@.adjust_pn_in_corpus(-1, -1, true);
RETURN NEXT is(content, E'1\tsi-\n2\ta A') FROM @extschema:cuneiform_serialize_corpus@.transliterations_serialized WHERE transliteration_id = -1;
END;
$BODY$;

CREATE OR REPLACE FUNCTION test_pns_merge_suffixed ()
    RETURNS SETOF text
    VOLATILE
    LANGUAGE PLPGSQL
    AS 
$BODY$
BEGIN
UPDATE @extschema:cuneiform_pn_tables@.pn_variants SET sign_meanings = @extschema:cuneiform_parser@.parse_to_sign_meanings('lugal') WHERE pn_id = -1 AND pn_variant_no = 0;
INSERT INTO @extschema:cuneiform_pn_tables@.pns OVERRIDING SYSTEM VALUE VALUES (-2, 'person', 'sumerian', NULL);
INSERT INTO @extschema:cuneiform_pn_tables@.pn_variants VALUES
  (-2, 0, @extschema:cuneiform_parser@.parse_to_sign_meanings('lugal-e')),
  (-2, 1, @extschema:cuneiform_parser@.parse_to_sign_meanings('lugal-ra')),
  (-2, 2, @extschema:cuneiform_parser@.parse_to_sign_meanings('lugal-ke4'));
CALL @extschema:cuneiform_pns@.merge_suffixed_pns(-1, -2);
RETURN NEXT bag_eq(
  $$SELECT pn_variant_no, value_ids FROM @extschema:cuneiform_pn_tables@.pn_variants_suffixes WHERE pn_id = -1$$,
  $$SELECT 0, ARRAY[value_id] FROM @extschema:cuneiform_signlist@.value_variants WHERE value IN ('e', 'ra', 'ke4')$$,
  'every variant of the second PN becomes a suffix');
RETURN NEXT is(count(*), 1::bigint, 'no variants are left over') FROM @extschema:cuneiform_pn_tables@.pn_variants WHERE pn_id = -1;
RETURN NEXT is(count(*), 0::bigint, 'second PN is deleted') FROM @extschema:cuneiform_pn_tables@.pns WHERE pn_id = -2;
END;
$BODY$;
