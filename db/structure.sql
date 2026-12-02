SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: numeric; Type: COLLATION; Schema: public; Owner: -
--

CREATE COLLATION public."numeric" (provider = icu, locale = 'en-u-kn');


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: active_storage_attachments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_attachments (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    name character varying NOT NULL,
    record_id bigint NOT NULL,
    record_type character varying NOT NULL
);


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_attachments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_attachments_id_seq OWNED BY public.active_storage_attachments.id;


--
-- Name: active_storage_blobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_blobs (
    id bigint NOT NULL,
    byte_size bigint NOT NULL,
    checksum character varying,
    content_type character varying,
    created_at timestamp(6) without time zone NOT NULL,
    filename character varying NOT NULL,
    key character varying NOT NULL,
    metadata text,
    service_name character varying NOT NULL
);


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_blobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_blobs_id_seq OWNED BY public.active_storage_blobs.id;


--
-- Name: active_storage_variant_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_variant_records (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    variation_digest character varying NOT NULL
);


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_variant_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_variant_records_id_seq OWNED BY public.active_storage_variant_records.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: bulk_actions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.bulk_actions (
    id bigint NOT NULL,
    action_type character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    description text,
    druid_count_fail integer DEFAULT 0 NOT NULL,
    druid_count_success integer DEFAULT 0 NOT NULL,
    druid_count_total integer DEFAULT 0 NOT NULL,
    status character varying DEFAULT 'created'::character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_id bigint NOT NULL,
    settled_at timestamp(6) without time zone,
    settled_email_sent_at timestamp(6) without time zone
);


--
-- Name: bulk_actions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.bulk_actions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: bulk_actions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.bulk_actions_id_seq OWNED BY public.bulk_actions.id;


--
-- Name: content_file_binaries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_file_binaries (
    id bigint NOT NULL,
    basename character varying NOT NULL,
    content_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    extname character varying NOT NULL,
    file_location character varying NOT NULL,
    filepath character varying NOT NULL,
    md5_digest character varying,
    mime_type character varying,
    path_parts character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    sha1_digest character varying,
    size bigint,
    updated_at timestamp(6) without time zone NOT NULL,
    mount_path character varying,
    height integer,
    width integer
);


--
-- Name: content_file_binaries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.content_file_binaries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: content_file_binaries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.content_file_binaries_id_seq OWNED BY public.content_file_binaries.id;


--
-- Name: content_file_sets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_file_sets (
    id bigint NOT NULL,
    content_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    external_identifier character varying,
    file_set_type character varying NOT NULL,
    label character varying NOT NULL,
    "position" integer NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: content_file_sets_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.content_file_sets_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: content_file_sets_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.content_file_sets_id_seq OWNED BY public.content_file_sets.id;


--
-- Name: content_files; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.content_files (
    id bigint NOT NULL,
    content_file_binary_id bigint NOT NULL,
    content_file_set_id bigint NOT NULL,
    corrected_for_accessibility boolean DEFAULT false NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    download character varying NOT NULL,
    external_identifier character varying,
    label character varying NOT NULL,
    language_tag character varying,
    location character varying,
    "position" integer NOT NULL,
    preserve boolean NOT NULL,
    publish boolean NOT NULL,
    sdr_generated_text boolean DEFAULT false NOT NULL,
    shelve boolean NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    use character varying,
    view character varying NOT NULL
);


--
-- Name: content_files_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.content_files_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: content_files_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.content_files_id_seq OWNED BY public.content_files.id;


--
-- Name: contents; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contents (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    druid character varying NOT NULL,
    immutable boolean DEFAULT true NOT NULL,
    lock character varying NOT NULL,
    staging_state character varying DEFAULT 'staging_not_in_progress'::character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    mount_state character varying DEFAULT 'discovery_not_in_progress'::character varying NOT NULL,
    perform_ocr boolean DEFAULT false NOT NULL,
    ocr_languages jsonb DEFAULT '[]'::jsonb NOT NULL,
    perform_speech_to_text boolean DEFAULT false NOT NULL,
    structuring_state character varying DEFAULT 'structuring_not_in_progress'::character varying NOT NULL,
    step character varying DEFAULT 'details'::character varying NOT NULL,
    content_type character varying,
    viewing_direction character varying,
    with_embargo boolean,
    embargo_release_date timestamp(6) without time zone,
    access_view character varying,
    access_download character varying,
    access_location character varying,
    embargo_view character varying,
    embargo_download character varying,
    embargo_location character varying,
    overwrite_file_access boolean,
    version_description character varying,
    purpose character varying DEFAULT 'manage_files'::character varying NOT NULL
);


--
-- Name: contents_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.contents_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: contents_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.contents_id_seq OWNED BY public.contents.id;


--
-- Name: druid_lists; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.druid_lists (
    id bigint NOT NULL,
    druids text[] NOT NULL,
    digest character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: druid_lists_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.druid_lists_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: druid_lists_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.druid_lists_id_seq OWNED BY public.druid_lists.id;


--
-- Name: email_opt_outs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_opt_outs (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    notifier_kind character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: email_opt_outs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.email_opt_outs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: email_opt_outs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.email_opt_outs_id_seq OWNED BY public.email_opt_outs.id;


--
-- Name: form_validation_actions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.form_validation_actions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    form_payload jsonb NOT NULL,
    error_data jsonb,
    status character varying DEFAULT 'created'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: form_validation_actions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.form_validation_actions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: form_validation_actions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.form_validation_actions_id_seq OWNED BY public.form_validation_actions.id;


--
-- Name: item_deposit_actions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.item_deposit_actions (
    id bigint NOT NULL,
    multi_item_deposit_action_id bigint NOT NULL,
    content_id bigint,
    druid character varying NOT NULL,
    path character varying NOT NULL,
    manifest_line_number integer NOT NULL,
    discovery_errors jsonb DEFAULT '[]'::jsonb NOT NULL,
    discovery_warnings jsonb DEFAULT '[]'::jsonb NOT NULL,
    structural_csv_errors jsonb DEFAULT '[]'::jsonb NOT NULL,
    content_type_structure_errors jsonb DEFAULT '[]'::jsonb NOT NULL,
    content_type_structure_warnings jsonb DEFAULT '[]'::jsonb NOT NULL,
    deposit_errors jsonb DEFAULT '[]'::jsonb NOT NULL,
    file_changes jsonb DEFAULT '{}'::jsonb NOT NULL,
    initial_version boolean,
    content_type character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: item_deposit_actions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.item_deposit_actions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: item_deposit_actions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.item_deposit_actions_id_seq OWNED BY public.item_deposit_actions.id;


--
-- Name: item_deposit_file_changes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.item_deposit_file_changes (
    id bigint NOT NULL,
    item_deposit_action_id bigint NOT NULL,
    filepath character varying NOT NULL,
    change_type character varying NOT NULL
);


--
-- Name: item_deposit_file_changes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.item_deposit_file_changes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: item_deposit_file_changes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.item_deposit_file_changes_id_seq OWNED BY public.item_deposit_file_changes.id;


--
-- Name: last_searches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.last_searches (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    search_form_attributes jsonb NOT NULL,
    total_results integer NOT NULL,
    search_position integer,
    search_position_druid character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: last_searches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.last_searches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: last_searches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.last_searches_id_seq OWNED BY public.last_searches.id;


--
-- Name: multi_item_deposit_actions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.multi_item_deposit_actions (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    description character varying,
    file_location character varying DEFAULT 'mount'::character varying NOT NULL,
    mount_path character varying,
    step character varying DEFAULT 'discovery'::character varying NOT NULL,
    discovery_state character varying DEFAULT 'discovery_not_in_progress'::character varying NOT NULL,
    structuring_state character varying DEFAULT 'structuring_not_in_progress'::character varying NOT NULL,
    initiating_deposit_state character varying DEFAULT 'initiating_deposit_not_in_progress'::character varying NOT NULL,
    structural_metadata_csv text,
    structural_metadata_csv_source character varying,
    publish_preserve_all boolean DEFAULT false NOT NULL,
    size bigint,
    version_description character varying,
    perform_ocr boolean DEFAULT false NOT NULL,
    ocr_languages jsonb DEFAULT '[]'::jsonb NOT NULL,
    discovery_started_at timestamp(6) without time zone,
    discovery_completed_at timestamp(6) without time zone,
    structuring_started_at timestamp(6) without time zone,
    structuring_completed_at timestamp(6) without time zone,
    initiating_deposit_started_at timestamp(6) without time zone,
    initiating_deposit_completed_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    manifest_source character varying DEFAULT 'upload'::character varying NOT NULL,
    manifest_csv text,
    globus_path character varying,
    perform_speech_to_text boolean DEFAULT false NOT NULL,
    manifest_filename character varying,
    structural_metadata_csv_filename character varying,
    settled_at timestamp(6) without time zone,
    settled_email_sent_at timestamp(6) without time zone,
    file_count integer
);


--
-- Name: multi_item_deposit_actions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.multi_item_deposit_actions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: multi_item_deposit_actions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.multi_item_deposit_actions_id_seq OWNED BY public.multi_item_deposit_actions.id;


--
-- Name: multi_item_deposit_recipients; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.multi_item_deposit_recipients (
    id bigint NOT NULL,
    multi_item_deposit_action_id bigint NOT NULL,
    user_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: multi_item_deposit_recipients_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.multi_item_deposit_recipients_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: multi_item_deposit_recipients_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.multi_item_deposit_recipients_id_seq OWNED BY public.multi_item_deposit_recipients.id;


--
-- Name: noticed_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.noticed_events (
    id bigint NOT NULL,
    type character varying,
    record_type character varying,
    record_id bigint,
    params jsonb,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    notifications_count integer
);


--
-- Name: noticed_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.noticed_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: noticed_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.noticed_events_id_seq OWNED BY public.noticed_events.id;


--
-- Name: noticed_notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.noticed_notifications (
    id bigint NOT NULL,
    type character varying,
    event_id bigint NOT NULL,
    recipient_type character varying NOT NULL,
    recipient_id bigint NOT NULL,
    read_at timestamp(6) without time zone,
    seen_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: noticed_notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.noticed_notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: noticed_notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.noticed_notifications_id_seq OWNED BY public.noticed_notifications.id;


--
-- Name: permissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.permissions (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    permission_type character varying NOT NULL,
    target_druid character varying,
    updated_at timestamp(6) without time zone NOT NULL,
    workgroup character varying NOT NULL
);


--
-- Name: permissions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.permissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: permissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.permissions_id_seq OWNED BY public.permissions.id;


--
-- Name: pinned_objects; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pinned_objects (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    druid character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: pinned_objects_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pinned_objects_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pinned_objects_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pinned_objects_id_seq OWNED BY public.pinned_objects.id;


--
-- Name: pinned_searches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pinned_searches (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    search_form_attributes jsonb NOT NULL,
    search_form_md5 character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: pinned_searches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pinned_searches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pinned_searches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pinned_searches_id_seq OWNED BY public.pinned_searches.id;


--
-- Name: pinned_tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pinned_tags (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    tag character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    user_id bigint NOT NULL
);


--
-- Name: pinned_tags_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pinned_tags_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pinned_tags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pinned_tags_id_seq OWNED BY public.pinned_tags.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: tracked_deposit_recipients; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tracked_deposit_recipients (
    id bigint NOT NULL,
    tracked_deposit_id bigint NOT NULL,
    user_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: tracked_deposit_recipients_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tracked_deposit_recipients_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tracked_deposit_recipients_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tracked_deposit_recipients_id_seq OWNED BY public.tracked_deposit_recipients.id;


--
-- Name: tracked_deposits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tracked_deposits (
    id bigint NOT NULL,
    druid character varying NOT NULL,
    version integer NOT NULL,
    user_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    staging_failed_at timestamp(6) without time zone,
    process_errored_at timestamp(6) without time zone,
    item_deposit_action_id bigint,
    bulk_action_id bigint
);


--
-- Name: tracked_deposits_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tracked_deposits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tracked_deposits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tracked_deposits_id_seq OWNED BY public.tracked_deposits.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    email_address character varying NOT NULL,
    groups character varying[] DEFAULT '{}'::character varying[],
    name character varying NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: active_storage_attachments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET DEFAULT nextval('public.active_storage_attachments_id_seq'::regclass);


--
-- Name: active_storage_blobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET DEFAULT nextval('public.active_storage_blobs_id_seq'::regclass);


--
-- Name: active_storage_variant_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET DEFAULT nextval('public.active_storage_variant_records_id_seq'::regclass);


--
-- Name: bulk_actions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_actions ALTER COLUMN id SET DEFAULT nextval('public.bulk_actions_id_seq'::regclass);


--
-- Name: content_file_binaries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_file_binaries ALTER COLUMN id SET DEFAULT nextval('public.content_file_binaries_id_seq'::regclass);


--
-- Name: content_file_sets id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_file_sets ALTER COLUMN id SET DEFAULT nextval('public.content_file_sets_id_seq'::regclass);


--
-- Name: content_files id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_files ALTER COLUMN id SET DEFAULT nextval('public.content_files_id_seq'::regclass);


--
-- Name: contents id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contents ALTER COLUMN id SET DEFAULT nextval('public.contents_id_seq'::regclass);


--
-- Name: druid_lists id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.druid_lists ALTER COLUMN id SET DEFAULT nextval('public.druid_lists_id_seq'::regclass);


--
-- Name: email_opt_outs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_opt_outs ALTER COLUMN id SET DEFAULT nextval('public.email_opt_outs_id_seq'::regclass);


--
-- Name: form_validation_actions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_validation_actions ALTER COLUMN id SET DEFAULT nextval('public.form_validation_actions_id_seq'::regclass);


--
-- Name: item_deposit_actions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_deposit_actions ALTER COLUMN id SET DEFAULT nextval('public.item_deposit_actions_id_seq'::regclass);


--
-- Name: item_deposit_file_changes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_deposit_file_changes ALTER COLUMN id SET DEFAULT nextval('public.item_deposit_file_changes_id_seq'::regclass);


--
-- Name: last_searches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.last_searches ALTER COLUMN id SET DEFAULT nextval('public.last_searches_id_seq'::regclass);


--
-- Name: multi_item_deposit_actions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_item_deposit_actions ALTER COLUMN id SET DEFAULT nextval('public.multi_item_deposit_actions_id_seq'::regclass);


--
-- Name: multi_item_deposit_recipients id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_item_deposit_recipients ALTER COLUMN id SET DEFAULT nextval('public.multi_item_deposit_recipients_id_seq'::regclass);


--
-- Name: noticed_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.noticed_events ALTER COLUMN id SET DEFAULT nextval('public.noticed_events_id_seq'::regclass);


--
-- Name: noticed_notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.noticed_notifications ALTER COLUMN id SET DEFAULT nextval('public.noticed_notifications_id_seq'::regclass);


--
-- Name: permissions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permissions ALTER COLUMN id SET DEFAULT nextval('public.permissions_id_seq'::regclass);


--
-- Name: pinned_objects id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_objects ALTER COLUMN id SET DEFAULT nextval('public.pinned_objects_id_seq'::regclass);


--
-- Name: pinned_searches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_searches ALTER COLUMN id SET DEFAULT nextval('public.pinned_searches_id_seq'::regclass);


--
-- Name: pinned_tags id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_tags ALTER COLUMN id SET DEFAULT nextval('public.pinned_tags_id_seq'::regclass);


--
-- Name: tracked_deposit_recipients id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposit_recipients ALTER COLUMN id SET DEFAULT nextval('public.tracked_deposit_recipients_id_seq'::regclass);


--
-- Name: tracked_deposits id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposits ALTER COLUMN id SET DEFAULT nextval('public.tracked_deposits_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: active_storage_attachments active_storage_attachments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT active_storage_attachments_pkey PRIMARY KEY (id);


--
-- Name: active_storage_blobs active_storage_blobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT active_storage_blobs_pkey PRIMARY KEY (id);


--
-- Name: active_storage_variant_records active_storage_variant_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT active_storage_variant_records_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: bulk_actions bulk_actions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_actions
    ADD CONSTRAINT bulk_actions_pkey PRIMARY KEY (id);


--
-- Name: content_file_binaries content_file_binaries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_file_binaries
    ADD CONSTRAINT content_file_binaries_pkey PRIMARY KEY (id);


--
-- Name: content_file_sets content_file_sets_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_file_sets
    ADD CONSTRAINT content_file_sets_pkey PRIMARY KEY (id);


--
-- Name: content_files content_files_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_files
    ADD CONSTRAINT content_files_pkey PRIMARY KEY (id);


--
-- Name: contents contents_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contents
    ADD CONSTRAINT contents_pkey PRIMARY KEY (id);


--
-- Name: druid_lists druid_lists_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.druid_lists
    ADD CONSTRAINT druid_lists_pkey PRIMARY KEY (id);


--
-- Name: email_opt_outs email_opt_outs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_opt_outs
    ADD CONSTRAINT email_opt_outs_pkey PRIMARY KEY (id);


--
-- Name: form_validation_actions form_validation_actions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_validation_actions
    ADD CONSTRAINT form_validation_actions_pkey PRIMARY KEY (id);


--
-- Name: item_deposit_actions item_deposit_actions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_deposit_actions
    ADD CONSTRAINT item_deposit_actions_pkey PRIMARY KEY (id);


--
-- Name: item_deposit_file_changes item_deposit_file_changes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_deposit_file_changes
    ADD CONSTRAINT item_deposit_file_changes_pkey PRIMARY KEY (id);


--
-- Name: last_searches last_searches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.last_searches
    ADD CONSTRAINT last_searches_pkey PRIMARY KEY (id);


--
-- Name: multi_item_deposit_actions multi_item_deposit_actions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_item_deposit_actions
    ADD CONSTRAINT multi_item_deposit_actions_pkey PRIMARY KEY (id);


--
-- Name: multi_item_deposit_recipients multi_item_deposit_recipients_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_item_deposit_recipients
    ADD CONSTRAINT multi_item_deposit_recipients_pkey PRIMARY KEY (id);


--
-- Name: noticed_events noticed_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.noticed_events
    ADD CONSTRAINT noticed_events_pkey PRIMARY KEY (id);


--
-- Name: noticed_notifications noticed_notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.noticed_notifications
    ADD CONSTRAINT noticed_notifications_pkey PRIMARY KEY (id);


--
-- Name: permissions permissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.permissions
    ADD CONSTRAINT permissions_pkey PRIMARY KEY (id);


--
-- Name: pinned_objects pinned_objects_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_objects
    ADD CONSTRAINT pinned_objects_pkey PRIMARY KEY (id);


--
-- Name: pinned_searches pinned_searches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_searches
    ADD CONSTRAINT pinned_searches_pkey PRIMARY KEY (id);


--
-- Name: pinned_tags pinned_tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_tags
    ADD CONSTRAINT pinned_tags_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: tracked_deposit_recipients tracked_deposit_recipients_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposit_recipients
    ADD CONSTRAINT tracked_deposit_recipients_pkey PRIMARY KEY (id);


--
-- Name: tracked_deposits tracked_deposits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposits
    ADD CONSTRAINT tracked_deposits_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: idx_on_multi_item_deposit_action_id_user_id_7fdbd1bcb6; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_multi_item_deposit_action_id_user_id_7fdbd1bcb6 ON public.multi_item_deposit_recipients USING btree (multi_item_deposit_action_id, user_id);


--
-- Name: idx_on_tracked_deposit_id_user_id_51aa69287c; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_tracked_deposit_id_user_id_51aa69287c ON public.tracked_deposit_recipients USING btree (tracked_deposit_id, user_id);


--
-- Name: idx_on_workgroup_permission_type_target_druid_05a2ba0d8f; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_on_workgroup_permission_type_target_druid_05a2ba0d8f ON public.permissions USING btree (workgroup, permission_type, target_druid) NULLS NOT DISTINCT;


--
-- Name: index_active_storage_attachments_on_blob_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_storage_attachments_on_blob_id ON public.active_storage_attachments USING btree (blob_id);


--
-- Name: index_active_storage_attachments_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_attachments_uniqueness ON public.active_storage_attachments USING btree (record_type, record_id, name, blob_id);


--
-- Name: index_active_storage_blobs_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_blobs_on_key ON public.active_storage_blobs USING btree (key);


--
-- Name: index_active_storage_variant_records_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_variant_records_uniqueness ON public.active_storage_variant_records USING btree (blob_id, variation_digest);


--
-- Name: index_bulk_actions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_bulk_actions_on_user_id ON public.bulk_actions USING btree (user_id);


--
-- Name: index_content_file_binaries_on_content_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_content_file_binaries_on_content_id ON public.content_file_binaries USING btree (content_id);


--
-- Name: index_content_file_binaries_on_content_id_and_filepath; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_content_file_binaries_on_content_id_and_filepath ON public.content_file_binaries USING btree (content_id, filepath);


--
-- Name: index_content_file_sets_on_content_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_content_file_sets_on_content_id ON public.content_file_sets USING btree (content_id);


--
-- Name: index_content_file_sets_on_content_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_content_file_sets_on_content_id_and_position ON public.content_file_sets USING btree (content_id, "position");


--
-- Name: index_content_files_on_content_file_binary_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_content_files_on_content_file_binary_id ON public.content_files USING btree (content_file_binary_id);


--
-- Name: index_content_files_on_content_file_set_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_content_files_on_content_file_set_id ON public.content_files USING btree (content_file_set_id);


--
-- Name: index_content_files_on_content_file_set_id_and_position; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_content_files_on_content_file_set_id_and_position ON public.content_files USING btree (content_file_set_id, "position");


--
-- Name: index_contents_on_druid_and_lock_and_immutable; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_contents_on_druid_and_lock_and_immutable ON public.contents USING btree (druid, lock, immutable);


--
-- Name: index_contents_on_druid_and_lock_immutable; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_contents_on_druid_and_lock_immutable ON public.contents USING btree (druid, lock) WHERE immutable;


--
-- Name: index_contents_on_druid_and_lock_manage_files; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_contents_on_druid_and_lock_manage_files ON public.contents USING btree (druid, lock) WHERE ((NOT immutable) AND ((purpose)::text = 'manage_files'::text));


--
-- Name: index_druid_lists_on_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_druid_lists_on_digest ON public.druid_lists USING btree (digest);


--
-- Name: index_email_opt_outs_on_user_id_and_notifier_kind; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_email_opt_outs_on_user_id_and_notifier_kind ON public.email_opt_outs USING btree (user_id, notifier_kind);


--
-- Name: index_form_validation_actions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_form_validation_actions_on_user_id ON public.form_validation_actions USING btree (user_id);


--
-- Name: index_item_deposit_actions_on_content_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_item_deposit_actions_on_content_id ON public.item_deposit_actions USING btree (content_id);


--
-- Name: index_item_deposit_actions_on_druid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_item_deposit_actions_on_druid ON public.item_deposit_actions USING btree (druid);


--
-- Name: index_item_deposit_actions_on_multi_item_deposit_and_druid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_item_deposit_actions_on_multi_item_deposit_and_druid ON public.item_deposit_actions USING btree (multi_item_deposit_action_id, druid);


--
-- Name: index_item_deposit_file_changes_on_action_id_and_filepath; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_item_deposit_file_changes_on_action_id_and_filepath ON public.item_deposit_file_changes USING btree (item_deposit_action_id, filepath);


--
-- Name: index_last_searches_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_last_searches_on_user_id ON public.last_searches USING btree (user_id);


--
-- Name: index_multi_item_deposit_actions_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_multi_item_deposit_actions_on_user_id ON public.multi_item_deposit_actions USING btree (user_id);


--
-- Name: index_multi_item_deposit_recipients_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_multi_item_deposit_recipients_on_user_id ON public.multi_item_deposit_recipients USING btree (user_id);


--
-- Name: index_noticed_events_on_record; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_noticed_events_on_record ON public.noticed_events USING btree (record_type, record_id);


--
-- Name: index_noticed_notifications_on_event_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_noticed_notifications_on_event_id ON public.noticed_notifications USING btree (event_id);


--
-- Name: index_noticed_notifications_on_recipient; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_noticed_notifications_on_recipient ON public.noticed_notifications USING btree (recipient_type, recipient_id);


--
-- Name: index_permissions_on_target_druid; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_permissions_on_target_druid ON public.permissions USING btree (target_druid);


--
-- Name: index_pinned_objects_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pinned_objects_on_user_id ON public.pinned_objects USING btree (user_id);


--
-- Name: index_pinned_objects_on_user_id_and_druid; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_pinned_objects_on_user_id_and_druid ON public.pinned_objects USING btree (user_id, druid);


--
-- Name: index_pinned_searches_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pinned_searches_on_user_id ON public.pinned_searches USING btree (user_id);


--
-- Name: index_pinned_searches_on_user_id_and_search_form_md5; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_pinned_searches_on_user_id_and_search_form_md5 ON public.pinned_searches USING btree (user_id, search_form_md5);


--
-- Name: index_pinned_tags_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_pinned_tags_on_user_id ON public.pinned_tags USING btree (user_id);


--
-- Name: index_pinned_tags_on_user_id_and_tag; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_pinned_tags_on_user_id_and_tag ON public.pinned_tags USING btree (user_id, tag);


--
-- Name: index_tracked_deposit_recipients_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_tracked_deposit_recipients_on_user_id ON public.tracked_deposit_recipients USING btree (user_id);


--
-- Name: index_tracked_deposits_on_bulk_action_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_tracked_deposits_on_bulk_action_id ON public.tracked_deposits USING btree (bulk_action_id);


--
-- Name: index_tracked_deposits_on_druid_and_version; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_tracked_deposits_on_druid_and_version ON public.tracked_deposits USING btree (druid, version);


--
-- Name: index_tracked_deposits_on_item_deposit_action_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_tracked_deposits_on_item_deposit_action_id ON public.tracked_deposits USING btree (item_deposit_action_id);


--
-- Name: index_tracked_deposits_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_tracked_deposits_on_user_id ON public.tracked_deposits USING btree (user_id);


--
-- Name: index_users_on_email_address; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_email_address ON public.users USING btree (email_address);


--
-- Name: content_file_binaries fk_rails_08676b556d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_file_binaries
    ADD CONSTRAINT fk_rails_08676b556d FOREIGN KEY (content_id) REFERENCES public.contents(id);


--
-- Name: last_searches fk_rails_1acf144b5a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.last_searches
    ADD CONSTRAINT fk_rails_1acf144b5a FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: content_files fk_rails_3148f8bb68; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_files
    ADD CONSTRAINT fk_rails_3148f8bb68 FOREIGN KEY (content_file_binary_id) REFERENCES public.content_file_binaries(id);


--
-- Name: email_opt_outs fk_rails_49136c1f4a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_opt_outs
    ADD CONSTRAINT fk_rails_49136c1f4a FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: pinned_objects fk_rails_4bde216498; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_objects
    ADD CONSTRAINT fk_rails_4bde216498 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: item_deposit_actions fk_rails_52fa2012d3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_deposit_actions
    ADD CONSTRAINT fk_rails_52fa2012d3 FOREIGN KEY (multi_item_deposit_action_id) REFERENCES public.multi_item_deposit_actions(id);


--
-- Name: multi_item_deposit_recipients fk_rails_5841b9ab6d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_item_deposit_recipients
    ADD CONSTRAINT fk_rails_5841b9ab6d FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: multi_item_deposit_recipients fk_rails_5a731bf625; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_item_deposit_recipients
    ADD CONSTRAINT fk_rails_5a731bf625 FOREIGN KEY (multi_item_deposit_action_id) REFERENCES public.multi_item_deposit_actions(id) ON DELETE CASCADE;


--
-- Name: tracked_deposit_recipients fk_rails_5b56f83266; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposit_recipients
    ADD CONSTRAINT fk_rails_5b56f83266 FOREIGN KEY (tracked_deposit_id) REFERENCES public.tracked_deposits(id) ON DELETE CASCADE;


--
-- Name: tracked_deposits fk_rails_70d7caf4a7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposits
    ADD CONSTRAINT fk_rails_70d7caf4a7 FOREIGN KEY (bulk_action_id) REFERENCES public.bulk_actions(id) ON DELETE CASCADE;


--
-- Name: pinned_tags fk_rails_7ee08fc325; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_tags
    ADD CONSTRAINT fk_rails_7ee08fc325 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: pinned_searches fk_rails_9363851b70; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pinned_searches
    ADD CONSTRAINT fk_rails_9363851b70 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: item_deposit_file_changes fk_rails_94061d62a3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_deposit_file_changes
    ADD CONSTRAINT fk_rails_94061d62a3 FOREIGN KEY (item_deposit_action_id) REFERENCES public.item_deposit_actions(id) ON DELETE CASCADE;


--
-- Name: tracked_deposits fk_rails_9450457005; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposits
    ADD CONSTRAINT fk_rails_9450457005 FOREIGN KEY (item_deposit_action_id) REFERENCES public.item_deposit_actions(id) ON DELETE CASCADE;


--
-- Name: active_storage_variant_records fk_rails_993965df05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_993965df05 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: content_files fk_rails_9c2751e3c0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_files
    ADD CONSTRAINT fk_rails_9c2751e3c0 FOREIGN KEY (content_file_set_id) REFERENCES public.content_file_sets(id);


--
-- Name: tracked_deposit_recipients fk_rails_9f7058bd88; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposit_recipients
    ADD CONSTRAINT fk_rails_9f7058bd88 FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: item_deposit_actions fk_rails_abf691f7d0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_deposit_actions
    ADD CONSTRAINT fk_rails_abf691f7d0 FOREIGN KEY (content_id) REFERENCES public.contents(id) ON DELETE SET NULL;


--
-- Name: tracked_deposits fk_rails_b30064419d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tracked_deposits
    ADD CONSTRAINT fk_rails_b30064419d FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: form_validation_actions fk_rails_b84cab4fe2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.form_validation_actions
    ADD CONSTRAINT fk_rails_b84cab4fe2 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: multi_item_deposit_actions fk_rails_bdbe999ffc; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.multi_item_deposit_actions
    ADD CONSTRAINT fk_rails_bdbe999ffc FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: active_storage_attachments fk_rails_c3b3935057; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_c3b3935057 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: bulk_actions fk_rails_d7e4ed32e0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.bulk_actions
    ADD CONSTRAINT fk_rails_d7e4ed32e0 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: content_file_sets fk_rails_d8595a7992; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.content_file_sets
    ADD CONSTRAINT fk_rails_d8595a7992 FOREIGN KEY (content_id) REFERENCES public.contents(id);


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261203120000'),
('20261202190000'),
('20261202120000'),
('20261201204747'),
('20261201120000'),
('20261130140000'),
('20261130130000'),
('20261130120000'),
('20261125220000'),
('20261125210000'),
('20261125140000'),
('20261125120000'),
('20261124230000'),
('20261124164108'),
('20261124164107'),
('20261113120001'),
('20261113120000'),
('20261103120000'),
('20261029120000'),
('20261028120000'),
('20261019120000'),
('20261016120000'),
('20261014120000'),
('20260925120000'),
('20260924170659'),
('20260924132418'),
('20260922120000'),
('20260916120000'),
('20260911123744'),
('20260820180000'),
('20260820170000'),
('20260818191652'),
('20260814125042'),
('20260813125653'),
('20260813125650'),
('20260813125648'),
('20260813125637'),
('20260809212959'),
('20251218120533'),
('20251216121418'),
('20251212114252'),
('20251212114139');

