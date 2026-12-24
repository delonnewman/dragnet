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

--
-- Name: que_validate_tags(jsonb); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.que_validate_tags(tags_array jsonb) RETURNS boolean
    LANGUAGE sql
    AS $$
  SELECT bool_and(
    jsonb_typeof(value) = 'string'
    AND
    char_length(value::text) <= 100
  )
  FROM jsonb_array_elements(tags_array)
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: que_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.que_jobs (
    priority smallint DEFAULT 100 NOT NULL,
    run_at timestamp with time zone DEFAULT now() NOT NULL,
    id bigint NOT NULL,
    job_class text NOT NULL,
    error_count integer DEFAULT 0 NOT NULL,
    last_error_message text,
    queue text DEFAULT 'default'::text NOT NULL,
    last_error_backtrace text,
    finished_at timestamp with time zone,
    expired_at timestamp with time zone,
    args jsonb DEFAULT '[]'::jsonb NOT NULL,
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    job_schema_version integer NOT NULL,
    kwargs jsonb DEFAULT '{}'::jsonb NOT NULL,
    CONSTRAINT error_length CHECK (((char_length(last_error_message) <= 500) AND (char_length(last_error_backtrace) <= 10000))),
    CONSTRAINT job_class_length CHECK ((char_length(
CASE job_class
    WHEN 'ActiveJob::QueueAdapters::QueAdapter::JobWrapper'::text THEN ((args -> 0) ->> 'job_class'::text)
    ELSE job_class
END) <= 200)),
    CONSTRAINT queue_length CHECK ((char_length(queue) <= 100)),
    CONSTRAINT valid_args CHECK ((jsonb_typeof(args) = 'array'::text)),
    CONSTRAINT valid_data CHECK (((jsonb_typeof(data) = 'object'::text) AND ((NOT (data ? 'tags'::text)) OR ((jsonb_typeof((data -> 'tags'::text)) = 'array'::text) AND (jsonb_array_length((data -> 'tags'::text)) <= 5) AND public.que_validate_tags((data -> 'tags'::text))))))
)
WITH (fillfactor='90');


--
-- Name: TABLE que_jobs; Type: COMMENT; Schema: public; Owner: -
--

COMMENT ON TABLE public.que_jobs IS '7';


--
-- Name: que_determine_job_state(public.que_jobs); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.que_determine_job_state(job public.que_jobs) RETURNS text
    LANGUAGE sql
    AS $$
  SELECT
    CASE
    WHEN job.expired_at  IS NOT NULL    THEN 'expired'
    WHEN job.finished_at IS NOT NULL    THEN 'finished'
    WHEN job.error_count > 0            THEN 'errored'
    WHEN job.run_at > CURRENT_TIMESTAMP THEN 'scheduled'
    ELSE                                     'ready'
    END
$$;


--
-- Name: que_job_notify(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.que_job_notify() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
  DECLARE
    locker_pid integer;
    sort_key json;
  BEGIN
    -- Don't do anything if the job is scheduled for a future time.
    IF NEW.run_at IS NOT NULL AND NEW.run_at > now() THEN
      RETURN null;
    END IF;

    -- Pick a locker to notify of the job's insertion, weighted by their number
    -- of workers. Should bounce pseudorandomly between lockers on each
    -- invocation, hence the md5-ordering, but still touch each one equally,
    -- hence the modulo using the job_id.
    SELECT pid
    INTO locker_pid
    FROM (
      SELECT *, last_value(row_number) OVER () + 1 AS count
      FROM (
        SELECT *, row_number() OVER () - 1 AS row_number
        FROM (
          SELECT *
          FROM public.que_lockers ql, generate_series(1, ql.worker_count) AS id
          WHERE
            listening AND
            queues @> ARRAY[NEW.queue] AND
            ql.job_schema_version = NEW.job_schema_version
          ORDER BY md5(pid::text || id::text)
        ) t1
      ) t2
    ) t3
    WHERE NEW.id % count = row_number;

    IF locker_pid IS NOT NULL THEN
      -- There's a size limit to what can be broadcast via LISTEN/NOTIFY, so
      -- rather than throw errors when someone enqueues a big job, just
      -- broadcast the most pertinent information, and let the locker query for
      -- the record after it's taken the lock. The worker will have to hit the
      -- DB in order to make sure the job is still visible anyway.
      SELECT row_to_json(t)
      INTO sort_key
      FROM (
        SELECT
          'job_available' AS message_type,
          NEW.queue       AS queue,
          NEW.priority    AS priority,
          NEW.id          AS id,
          -- Make sure we output timestamps as UTC ISO 8601
          to_char(NEW.run_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') AS run_at
      ) t;

      PERFORM pg_notify('que_listener_' || locker_pid::text, sort_key::text);
    END IF;

    RETURN null;
  END
$$;


--
-- Name: que_state_notify(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.que_state_notify() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
  DECLARE
    row record;
    message json;
    previous_state text;
    current_state text;
  BEGIN
    IF TG_OP = 'INSERT' THEN
      previous_state := 'nonexistent';
      current_state  := public.que_determine_job_state(NEW);
      row            := NEW;
    ELSIF TG_OP = 'DELETE' THEN
      previous_state := public.que_determine_job_state(OLD);
      current_state  := 'nonexistent';
      row            := OLD;
    ELSIF TG_OP = 'UPDATE' THEN
      previous_state := public.que_determine_job_state(OLD);
      current_state  := public.que_determine_job_state(NEW);

      -- If the state didn't change, short-circuit.
      IF previous_state = current_state THEN
        RETURN null;
      END IF;

      row := NEW;
    ELSE
      RAISE EXCEPTION 'Unrecognized TG_OP: %', TG_OP;
    END IF;

    SELECT row_to_json(t)
    INTO message
    FROM (
      SELECT
        'job_change' AS message_type,
        row.id       AS id,
        row.queue    AS queue,

        coalesce(row.data->'tags', '[]'::jsonb) AS tags,

        to_char(row.run_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') AS run_at,
        to_char(now()      AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') AS time,

        CASE row.job_class
        WHEN 'ActiveJob::QueueAdapters::QueAdapter::JobWrapper' THEN
          coalesce(
            row.args->0->>'job_class',
            'ActiveJob::QueueAdapters::QueAdapter::JobWrapper'
          )
        ELSE
          row.job_class
        END AS job_class,

        previous_state AS previous_state,
        current_state  AS current_state
    ) t;

    PERFORM pg_notify('que_state', message::text);

    RETURN null;
  END
$$;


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
-- Name: que_jobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.que_jobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: que_jobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.que_jobs_id_seq OWNED BY public.que_jobs.id;


--
-- Name: que_lockers; Type: TABLE; Schema: public; Owner: -
--

CREATE UNLOGGED TABLE public.que_lockers (
    pid integer NOT NULL,
    worker_count integer NOT NULL,
    worker_priorities integer[] NOT NULL,
    ruby_pid integer NOT NULL,
    ruby_hostname text NOT NULL,
    queues text[] NOT NULL,
    listening boolean NOT NULL,
    job_schema_version integer DEFAULT 1,
    CONSTRAINT valid_queues CHECK (((array_ndims(queues) = 1) AND (array_length(queues, 1) IS NOT NULL))),
    CONSTRAINT valid_worker_priorities CHECK (((array_ndims(worker_priorities) = 1) AND (array_length(worker_priorities, 1) IS NOT NULL)))
);


--
-- Name: que_values; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.que_values (
    key text NOT NULL,
    value jsonb DEFAULT '{}'::jsonb NOT NULL,
    CONSTRAINT valid_value CHECK ((jsonb_typeof(value) = 'object'::text))
)
WITH (fillfactor='90');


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
-- Name: que_jobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.que_jobs ALTER COLUMN id SET DEFAULT nextval('public.que_jobs_id_seq'::regclass);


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
-- Name: que_jobs que_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.que_jobs
    ADD CONSTRAINT que_jobs_pkey PRIMARY KEY (id);


--
-- Name: que_lockers que_lockers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.que_lockers
    ADD CONSTRAINT que_lockers_pkey PRIMARY KEY (pid);


--
-- Name: que_values que_values_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.que_values
    ADD CONSTRAINT que_values_pkey PRIMARY KEY (key);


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
-- Name: que_jobs_args_gin_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX que_jobs_args_gin_idx ON public.que_jobs USING gin (args jsonb_path_ops);


--
-- Name: que_jobs_data_gin_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX que_jobs_data_gin_idx ON public.que_jobs USING gin (data jsonb_path_ops);


--
-- Name: que_jobs_kwargs_gin_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX que_jobs_kwargs_gin_idx ON public.que_jobs USING gin (kwargs jsonb_path_ops);


--
-- Name: que_poll_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX que_poll_idx ON public.que_jobs USING btree (job_schema_version, queue, priority, run_at, id) WHERE ((finished_at IS NULL) AND (expired_at IS NULL));


--
-- Name: que_jobs que_job_notify; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER que_job_notify AFTER INSERT ON public.que_jobs FOR EACH ROW WHEN ((NOT (COALESCE(current_setting('que.skip_notify'::text, true), ''::text) = 'true'::text))) EXECUTE FUNCTION public.que_job_notify();


--
-- Name: que_jobs que_state_notify; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER que_state_notify AFTER INSERT OR DELETE OR UPDATE ON public.que_jobs FOR EACH ROW WHEN ((NOT (COALESCE(current_setting('que.skip_notify'::text, true), ''::text) = 'true'::text))) EXECUTE FUNCTION public.que_state_notify();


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
('20261224183719'),
('20230707221532'),
('20230705001231'),
('20230203233153'),
('20220514023941');

