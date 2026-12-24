SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: ahoy_events; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ahoy_events (
    id bigint NOT NULL,
    visit_id bigint,
    user_id bigint,
    name character varying,
    properties jsonb,
    "time" timestamp(6) without time zone
);


--
-- Name: ahoy_events_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ahoy_events_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ahoy_events_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ahoy_events_id_seq OWNED BY public.ahoy_events.id;


--
-- Name: ahoy_visits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ahoy_visits (
    id bigint NOT NULL,
    visit_token character varying,
    visitor_token character varying,
    user_id bigint,
    ip character varying,
    user_agent text,
    referrer text,
    referring_domain character varying,
    landing_page text,
    browser character varying,
    os character varying,
    device_type character varying,
    country character varying,
    region character varying,
    city character varying,
    latitude double precision,
    longitude double precision,
    utm_source character varying,
    utm_medium character varying,
    utm_term character varying,
    utm_content character varying,
    utm_campaign character varying,
    app_version character varying,
    os_version character varying,
    platform character varying,
    started_at timestamp(6) without time zone
);


--
-- Name: ahoy_visits_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ahoy_visits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ahoy_visits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ahoy_visits_id_seq OWNED BY public.ahoy_visits.id;


--
-- Name: answers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.answers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    survey_id uuid NOT NULL,
    reply_id uuid NOT NULL,
    question_id uuid NOT NULL,
    type_class_name character varying NOT NULL,
    question_option_id bigint,
    short_text_value character varying,
    long_text_value text,
    integer_value integer,
    boolean_value boolean,
    float_value numeric,
    time_value time without time zone,
    date_value date,
    retracted boolean DEFAULT false NOT NULL,
    retracted_at timestamp without time zone,
    meta_data jsonb,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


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
-- Name: data_grids; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.data_grids (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    survey_id uuid NOT NULL,
    author_id uuid NOT NULL,
    meta_data jsonb
);


--
-- Name: question_aliases; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.question_aliases (
    id bigint NOT NULL,
    reportable_type character varying NOT NULL,
    reportable_id bigint NOT NULL,
    question_id uuid NOT NULL,
    name character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: question_aliases_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.question_aliases_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: question_aliases_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.question_aliases_id_seq OWNED BY public.question_aliases.id;


--
-- Name: question_options; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.question_options (
    id bigint NOT NULL,
    question_id uuid NOT NULL,
    text character varying NOT NULL,
    weight integer,
    display_order integer DEFAULT 0 NOT NULL
);


--
-- Name: question_options_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.question_options_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: question_options_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.question_options_id_seq OWNED BY public.question_options.id;


--
-- Name: questions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.questions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    text character varying NOT NULL,
    hash_code bigint NOT NULL,
    display_order integer DEFAULT 0 NOT NULL,
    form_name character varying NOT NULL,
    required boolean DEFAULT false NOT NULL,
    type_class_name character varying NOT NULL,
    survey_id uuid NOT NULL,
    retracted boolean DEFAULT false NOT NULL,
    retracted_at timestamp without time zone,
    meta_data json
);


--
-- Name: record_changes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.record_changes (
    id bigint NOT NULL,
    survey_id uuid NOT NULL,
    retraction boolean DEFAULT false NOT NULL,
    record_class_name character varying NOT NULL,
    record_id uuid NOT NULL,
    changes jsonb,
    diff jsonb,
    applied boolean DEFAULT false NOT NULL,
    applied_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL,
    created_by uuid
);


--
-- Name: record_changes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.record_changes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: record_changes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.record_changes_id_seq OWNED BY public.record_changes.id;


--
-- Name: replies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.replies (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    survey_id uuid NOT NULL,
    user_id uuid,
    cached_answers_data json NOT NULL,
    csrf_token character varying NOT NULL,
    expires_at timestamp without time zone NOT NULL,
    submitted boolean DEFAULT false NOT NULL,
    submitted_at timestamp without time zone,
    retracted boolean DEFAULT false NOT NULL,
    retracted_at timestamp without time zone,
    meta_data json,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    ahoy_visit_id bigint
);


--
-- Name: saved_reports; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.saved_reports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    author_id uuid NOT NULL,
    name character varying NOT NULL,
    filters character varying,
    sort_by character varying,
    sort_direction character varying,
    meta_data json
);


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: survey_edits; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.survey_edits (
    id bigint NOT NULL,
    survey_id uuid NOT NULL,
    op character varying NOT NULL,
    details jsonb,
    applied_at timestamp without time zone,
    created_at timestamp without time zone
);


--
-- Name: survey_edits_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.survey_edits_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: survey_edits_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.survey_edits_id_seq OWNED BY public.survey_edits.id;


--
-- Name: surveys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.surveys (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying NOT NULL,
    slug character varying NOT NULL,
    type character varying DEFAULT 'Dragnet::Survey'::character varying NOT NULL,
    description character varying,
    author_id uuid NOT NULL,
    copy_of_id uuid,
    editing_status integer,
    record_changes_status integer,
    open boolean DEFAULT false NOT NULL,
    public boolean DEFAULT false NOT NULL,
    retracted boolean DEFAULT false NOT NULL,
    retracted_at timestamp without time zone,
    latest_submission_at timestamp without time zone,
    meta_data json,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: trigger_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trigger_executions (
    id bigint NOT NULL,
    trigger_registration_id uuid NOT NULL,
    status integer,
    output bytea,
    completed boolean DEFAULT false NOT NULL,
    completed_at timestamp without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: trigger_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.trigger_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: trigger_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.trigger_executions_id_seq OWNED BY public.trigger_executions.id;


--
-- Name: trigger_registrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.trigger_registrations (
    id bigint NOT NULL,
    survey_id uuid NOT NULL,
    trigger_class_name character varying DEFAULT 'Dragnet::Triggers::UserDefinedTrigger'::character varying NOT NULL,
    user_defined boolean DEFAULT true NOT NULL,
    logic bytea,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: trigger_registrations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.trigger_registrations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: trigger_registrations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.trigger_registrations_id_seq OWNED BY public.trigger_registrations.id;


--
-- Name: type_registrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.type_registrations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying NOT NULL,
    slug character varying NOT NULL,
    type_class_name character varying NOT NULL,
    abstract boolean DEFAULT false NOT NULL,
    parent_type_id uuid,
    meta_data json
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    login character varying NOT NULL,
    email character varying NOT NULL,
    name character varying NOT NULL,
    nickname character varying,
    admin boolean DEFAULT false NOT NULL,
    meta_data json,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    encrypted_password character varying DEFAULT ''::character varying NOT NULL,
    reset_password_token character varying,
    reset_password_sent_at timestamp(6) without time zone,
    remember_created_at timestamp(6) without time zone,
    sign_in_count integer DEFAULT 0 NOT NULL,
    current_sign_in_at timestamp(6) without time zone,
    last_sign_in_at timestamp(6) without time zone,
    current_sign_in_ip character varying,
    last_sign_in_ip character varying,
    confirmation_token character varying,
    confirmed_at timestamp(6) without time zone,
    confirmation_sent_at timestamp(6) without time zone,
    unconfirmed_email character varying
);


--
-- Name: ahoy_events id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ahoy_events ALTER COLUMN id SET DEFAULT nextval('public.ahoy_events_id_seq'::regclass);


--
-- Name: ahoy_visits id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ahoy_visits ALTER COLUMN id SET DEFAULT nextval('public.ahoy_visits_id_seq'::regclass);


--
-- Name: question_aliases id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_aliases ALTER COLUMN id SET DEFAULT nextval('public.question_aliases_id_seq'::regclass);


--
-- Name: question_options id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_options ALTER COLUMN id SET DEFAULT nextval('public.question_options_id_seq'::regclass);


--
-- Name: record_changes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.record_changes ALTER COLUMN id SET DEFAULT nextval('public.record_changes_id_seq'::regclass);


--
-- Name: survey_edits id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_edits ALTER COLUMN id SET DEFAULT nextval('public.survey_edits_id_seq'::regclass);


--
-- Name: trigger_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_executions ALTER COLUMN id SET DEFAULT nextval('public.trigger_executions_id_seq'::regclass);


--
-- Name: trigger_registrations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_registrations ALTER COLUMN id SET DEFAULT nextval('public.trigger_registrations_id_seq'::regclass);


--
-- Name: ahoy_events ahoy_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ahoy_events
    ADD CONSTRAINT ahoy_events_pkey PRIMARY KEY (id);


--
-- Name: ahoy_visits ahoy_visits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ahoy_visits
    ADD CONSTRAINT ahoy_visits_pkey PRIMARY KEY (id);


--
-- Name: answers answers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.answers
    ADD CONSTRAINT answers_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: data_grids data_grids_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_grids
    ADD CONSTRAINT data_grids_pkey PRIMARY KEY (id);


--
-- Name: question_aliases question_aliases_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_aliases
    ADD CONSTRAINT question_aliases_pkey PRIMARY KEY (id);


--
-- Name: question_options question_options_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_options
    ADD CONSTRAINT question_options_pkey PRIMARY KEY (id);


--
-- Name: questions questions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT questions_pkey PRIMARY KEY (id);


--
-- Name: record_changes record_changes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.record_changes
    ADD CONSTRAINT record_changes_pkey PRIMARY KEY (id);


--
-- Name: replies replies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.replies
    ADD CONSTRAINT replies_pkey PRIMARY KEY (id);


--
-- Name: saved_reports saved_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_reports
    ADD CONSTRAINT saved_reports_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: survey_edits survey_edits_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.survey_edits
    ADD CONSTRAINT survey_edits_pkey PRIMARY KEY (id);


--
-- Name: surveys surveys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.surveys
    ADD CONSTRAINT surveys_pkey PRIMARY KEY (id);


--
-- Name: trigger_executions trigger_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_executions
    ADD CONSTRAINT trigger_executions_pkey PRIMARY KEY (id);


--
-- Name: trigger_registrations trigger_registrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_registrations
    ADD CONSTRAINT trigger_registrations_pkey PRIMARY KEY (id);


--
-- Name: type_registrations type_registrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.type_registrations
    ADD CONSTRAINT type_registrations_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: index_ahoy_events_on_name_and_time; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ahoy_events_on_name_and_time ON public.ahoy_events USING btree (name, "time");


--
-- Name: index_ahoy_events_on_properties; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ahoy_events_on_properties ON public.ahoy_events USING gin (properties jsonb_path_ops);


--
-- Name: index_ahoy_events_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ahoy_events_on_user_id ON public.ahoy_events USING btree (user_id);


--
-- Name: index_ahoy_events_on_visit_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ahoy_events_on_visit_id ON public.ahoy_events USING btree (visit_id);


--
-- Name: index_ahoy_visits_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ahoy_visits_on_user_id ON public.ahoy_visits USING btree (user_id);


--
-- Name: index_ahoy_visits_on_visit_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_ahoy_visits_on_visit_token ON public.ahoy_visits USING btree (visit_token);


--
-- Name: index_answers_on_boolean_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_boolean_value ON public.answers USING btree (boolean_value);


--
-- Name: index_answers_on_date_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_date_value ON public.answers USING btree (date_value);


--
-- Name: index_answers_on_float_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_float_value ON public.answers USING btree (float_value);


--
-- Name: index_answers_on_integer_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_integer_value ON public.answers USING btree (integer_value);


--
-- Name: index_answers_on_long_text_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_long_text_value ON public.answers USING btree (long_text_value);


--
-- Name: index_answers_on_question_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_question_id ON public.answers USING btree (question_id);


--
-- Name: index_answers_on_question_option_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_question_option_id ON public.answers USING btree (question_option_id);


--
-- Name: index_answers_on_reply_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_reply_id ON public.answers USING btree (reply_id);


--
-- Name: index_answers_on_retracted; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_retracted ON public.answers USING btree (retracted);


--
-- Name: index_answers_on_retracted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_retracted_at ON public.answers USING btree (retracted_at);


--
-- Name: index_answers_on_short_text_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_short_text_value ON public.answers USING btree (short_text_value);


--
-- Name: index_answers_on_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_survey_id ON public.answers USING btree (survey_id);


--
-- Name: index_answers_on_time_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_time_value ON public.answers USING btree (time_value);


--
-- Name: index_answers_on_type_class_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_answers_on_type_class_name ON public.answers USING btree (type_class_name);


--
-- Name: index_data_grids_on_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_data_grids_on_author_id ON public.data_grids USING btree (author_id);


--
-- Name: index_data_grids_on_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_data_grids_on_survey_id ON public.data_grids USING btree (survey_id);


--
-- Name: index_data_grids_on_survey_id_and_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_data_grids_on_survey_id_and_author_id ON public.data_grids USING btree (survey_id, author_id);


--
-- Name: index_question_aliases_on_question_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_question_aliases_on_question_id ON public.question_aliases USING btree (question_id);


--
-- Name: index_question_aliases_on_reportable; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_question_aliases_on_reportable ON public.question_aliases USING btree (reportable_type, reportable_id);


--
-- Name: index_question_options_on_question_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_question_options_on_question_id ON public.question_options USING btree (question_id);


--
-- Name: index_question_options_on_text; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_question_options_on_text ON public.question_options USING btree (text);


--
-- Name: index_question_options_on_weight; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_question_options_on_weight ON public.question_options USING btree (weight);


--
-- Name: index_questions_on_form_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_questions_on_form_name ON public.questions USING btree (form_name);


--
-- Name: index_questions_on_hash_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_questions_on_hash_code ON public.questions USING btree (hash_code);


--
-- Name: index_questions_on_retracted; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_questions_on_retracted ON public.questions USING btree (retracted);


--
-- Name: index_questions_on_retracted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_questions_on_retracted_at ON public.questions USING btree (retracted_at);


--
-- Name: index_questions_on_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_questions_on_survey_id ON public.questions USING btree (survey_id);


--
-- Name: index_questions_on_type_class_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_questions_on_type_class_name ON public.questions USING btree (type_class_name);


--
-- Name: index_record_changes_on_applied; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_applied ON public.record_changes USING btree (applied);


--
-- Name: index_record_changes_on_applied_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_applied_at ON public.record_changes USING btree (applied_at);


--
-- Name: index_record_changes_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_created_at ON public.record_changes USING btree (created_at);


--
-- Name: index_record_changes_on_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_created_by ON public.record_changes USING btree (created_by);


--
-- Name: index_record_changes_on_record_class_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_record_class_name ON public.record_changes USING btree (record_class_name);


--
-- Name: index_record_changes_on_record_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_record_id ON public.record_changes USING btree (record_id);


--
-- Name: index_record_changes_on_retraction; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_retraction ON public.record_changes USING btree (retraction);


--
-- Name: index_record_changes_on_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_record_changes_on_survey_id ON public.record_changes USING btree (survey_id);


--
-- Name: index_replies_on_ahoy_visit_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replies_on_ahoy_visit_id ON public.replies USING btree (ahoy_visit_id);


--
-- Name: index_replies_on_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replies_on_expires_at ON public.replies USING btree (expires_at);


--
-- Name: index_replies_on_retracted; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replies_on_retracted ON public.replies USING btree (retracted);


--
-- Name: index_replies_on_retracted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replies_on_retracted_at ON public.replies USING btree (retracted_at);


--
-- Name: index_replies_on_submitted; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replies_on_submitted ON public.replies USING btree (submitted);


--
-- Name: index_replies_on_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replies_on_survey_id ON public.replies USING btree (survey_id);


--
-- Name: index_replies_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_replies_on_user_id ON public.replies USING btree (user_id);


--
-- Name: index_saved_reports_on_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_saved_reports_on_author_id ON public.saved_reports USING btree (author_id);


--
-- Name: index_survey_edits_on_applied_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_survey_edits_on_applied_at ON public.survey_edits USING btree (applied_at);


--
-- Name: index_survey_edits_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_survey_edits_on_created_at ON public.survey_edits USING btree (created_at);


--
-- Name: index_survey_edits_on_op; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_survey_edits_on_op ON public.survey_edits USING btree (op);


--
-- Name: index_survey_edits_on_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_survey_edits_on_survey_id ON public.survey_edits USING btree (survey_id);


--
-- Name: index_surveys_on_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_author_id ON public.surveys USING btree (author_id);


--
-- Name: index_surveys_on_copy_of_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_copy_of_id ON public.surveys USING btree (copy_of_id);


--
-- Name: index_surveys_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_created_at ON public.surveys USING btree (created_at);


--
-- Name: index_surveys_on_editing_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_editing_status ON public.surveys USING btree (editing_status);


--
-- Name: index_surveys_on_latest_submission_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_latest_submission_at ON public.surveys USING btree (latest_submission_at);


--
-- Name: index_surveys_on_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_name ON public.surveys USING btree (name);


--
-- Name: index_surveys_on_name_and_author_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_surveys_on_name_and_author_id ON public.surveys USING btree (name, author_id);


--
-- Name: index_surveys_on_open; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_open ON public.surveys USING btree (open);


--
-- Name: index_surveys_on_public; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_public ON public.surveys USING btree (public);


--
-- Name: index_surveys_on_record_changes_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_record_changes_status ON public.surveys USING btree (record_changes_status);


--
-- Name: index_surveys_on_retracted; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_retracted ON public.surveys USING btree (retracted);


--
-- Name: index_surveys_on_retracted_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_retracted_at ON public.surveys USING btree (retracted_at);


--
-- Name: index_surveys_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_slug ON public.surveys USING btree (slug);


--
-- Name: index_surveys_on_type; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_type ON public.surveys USING btree (type);


--
-- Name: index_surveys_on_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_surveys_on_updated_at ON public.surveys USING btree (updated_at);


--
-- Name: index_trigger_executions_on_completed; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_executions_on_completed ON public.trigger_executions USING btree (completed);


--
-- Name: index_trigger_executions_on_completed_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_executions_on_completed_at ON public.trigger_executions USING btree (completed_at);


--
-- Name: index_trigger_executions_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_executions_on_created_at ON public.trigger_executions USING btree (created_at);


--
-- Name: index_trigger_executions_on_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_executions_on_status ON public.trigger_executions USING btree (status);


--
-- Name: index_trigger_executions_on_trigger_registration_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_executions_on_trigger_registration_id ON public.trigger_executions USING btree (trigger_registration_id);


--
-- Name: index_trigger_executions_on_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_executions_on_updated_at ON public.trigger_executions USING btree (updated_at);


--
-- Name: index_trigger_registrations_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_registrations_on_created_at ON public.trigger_registrations USING btree (created_at);


--
-- Name: index_trigger_registrations_on_survey_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_registrations_on_survey_id ON public.trigger_registrations USING btree (survey_id);


--
-- Name: index_trigger_registrations_on_trigger_class_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_registrations_on_trigger_class_name ON public.trigger_registrations USING btree (trigger_class_name);


--
-- Name: index_trigger_registrations_on_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_registrations_on_updated_at ON public.trigger_registrations USING btree (updated_at);


--
-- Name: index_trigger_registrations_on_user_defined; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_trigger_registrations_on_user_defined ON public.trigger_registrations USING btree (user_defined);


--
-- Name: index_type_registrations_on_abstract; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_type_registrations_on_abstract ON public.type_registrations USING btree (abstract);


--
-- Name: index_type_registrations_on_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_type_registrations_on_name ON public.type_registrations USING btree (name);


--
-- Name: index_type_registrations_on_parent_type_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_type_registrations_on_parent_type_id ON public.type_registrations USING btree (parent_type_id);


--
-- Name: index_type_registrations_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_type_registrations_on_slug ON public.type_registrations USING btree (slug);


--
-- Name: index_users_on_confirmation_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_confirmation_token ON public.users USING btree (confirmation_token);


--
-- Name: index_users_on_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_created_at ON public.users USING btree (created_at);


--
-- Name: index_users_on_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_email ON public.users USING btree (email);


--
-- Name: index_users_on_login; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_login ON public.users USING btree (login);


--
-- Name: index_users_on_reset_password_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_reset_password_token ON public.users USING btree (reset_password_token);


--
-- Name: index_users_on_updated_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_users_on_updated_at ON public.users USING btree (updated_at);


--
-- Name: questions fk_rails_15f8f0ec98; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.questions
    ADD CONSTRAINT fk_rails_15f8f0ec98 FOREIGN KEY (survey_id) REFERENCES public.surveys(id) ON DELETE CASCADE;


--
-- Name: saved_reports fk_rails_4e91654a25; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_reports
    ADD CONSTRAINT fk_rails_4e91654a25 FOREIGN KEY (author_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: surveys fk_rails_aa4ae8ad5e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.surveys
    ADD CONSTRAINT fk_rails_aa4ae8ad5e FOREIGN KEY (author_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: question_options fk_rails_b9c5f61cf9; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.question_options
    ADD CONSTRAINT fk_rails_b9c5f61cf9 FOREIGN KEY (question_id) REFERENCES public.questions(id) ON DELETE CASCADE;


--
-- Name: data_grids fk_rails_d20141b6f2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.data_grids
    ADD CONSTRAINT fk_rails_d20141b6f2 FOREIGN KEY (author_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20230707221532'),
('20230705001231'),
('20230203233153'),
('20220514023941');

