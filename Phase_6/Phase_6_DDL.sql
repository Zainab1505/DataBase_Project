-- Phase 6: Complete DDL Script (PostgreSQL)

DROP TABLE IF EXISTS Maintenance_Log CASCADE;
DROP TABLE IF EXISTS Payment CASCADE;
DROP TABLE IF EXISTS Charging_Session CASCADE;
DROP TABLE IF EXISTS Booking CASCADE;
DROP TABLE IF EXISTS Station_Schedule CASCADE;
DROP TABLE IF EXISTS Charging_Port CASCADE;
DROP TABLE IF EXISTS Pricing_Rate CASCADE;
DROP TABLE IF EXISTS Connector_Type CASCADE;
DROP TABLE IF EXISTS Charging_Station CASCADE;
DROP TABLE IF EXISTS Account_Contact CASCADE;
DROP TABLE IF EXISTS Admin CASCADE;
DROP TABLE IF EXISTS User_Account CASCADE;

CREATE TABLE User_Account (
    account_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name     VARCHAR(50) NOT NULL,
    last_name      VARCHAR(50) NOT NULL,
    role           VARCHAR(10) NOT NULL CHECK (role IN ('User', 'Admin')),
    account_status VARCHAR(10) NOT NULL CHECK (account_status IN ('Active', 'Inactive')),
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Admin (
    account_id BIGINT PRIMARY KEY,
    CONSTRAINT fk_admin_account
        FOREIGN KEY (account_id) REFERENCES User_Account (account_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE Account_Contact (
    contact_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id    BIGINT NOT NULL,
    contact_type  VARCHAR(10) NOT NULL CHECK (contact_type IN ('Email', 'Phone')),
    contact_value VARCHAR(150) NOT NULL UNIQUE,
    CONSTRAINT fk_contact_account
        FOREIGN KEY (account_id) REFERENCES User_Account (account_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

CREATE TABLE Charging_Station (
    station_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    station_name   VARCHAR(100) NOT NULL,
    area           VARCHAR(100) NOT NULL,
    city           VARCHAR(100) NOT NULL,
    address_line   VARCHAR(200),
    station_status VARCHAR(10) NOT NULL CHECK (station_status IN ('Open', 'Closed')),
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE Connector_Type (
    connector_type_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    type_name         VARCHAR(50) NOT NULL UNIQUE,
    description       VARCHAR(200)
);

CREATE TABLE Charging_Port (
    port_id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    station_id        BIGINT NOT NULL,
    connector_type_id BIGINT NOT NULL,
    port_number       VARCHAR(20) NOT NULL,
    port_status       VARCHAR(15) NOT NULL CHECK (port_status IN ('Available', 'Occupied', 'Reserved', 'Maintenance')),
    CONSTRAINT uq_port_station_number UNIQUE (station_id, port_number),
    CONSTRAINT fk_port_station
        FOREIGN KEY (station_id) REFERENCES Charging_Station (station_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_port_connector
        FOREIGN KEY (connector_type_id) REFERENCES Connector_Type (connector_type_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

CREATE TABLE Pricing_Rate (
    rate_id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rate_per_kwh   NUMERIC(10, 2) NOT NULL CHECK (rate_per_kwh >= 0),
    effective_from TIMESTAMP NOT NULL,
    effective_to   TIMESTAMP,
    CONSTRAINT chk_rate_dates CHECK (effective_to IS NULL OR effective_to > effective_from)
);

CREATE TABLE Booking (
    booking_id        BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id        BIGINT NOT NULL,
    port_id           BIGINT NOT NULL,
    start_time        TIMESTAMP NOT NULL,
    end_time          TIMESTAMP NOT NULL,
    booking_status    VARCHAR(15) NOT NULL CHECK (booking_status IN ('Confirmed', 'Cancelled', 'Completed', 'No_Show')),
    cancellation_time TIMESTAMP,
    created_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_booking_times CHECK (end_time > start_time),
    CONSTRAINT chk_booking_cancellation CHECK (
        (booking_status = 'Cancelled' AND cancellation_time IS NOT NULL)
        OR (booking_status <> 'Cancelled' AND cancellation_time IS NULL)
    ),
    CONSTRAINT fk_booking_account
        FOREIGN KEY (account_id) REFERENCES User_Account (account_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_booking_port
        FOREIGN KEY (port_id) REFERENCES Charging_Port (port_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

CREATE TABLE Charging_Session (
    session_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id     BIGINT NOT NULL,
    port_id        BIGINT NOT NULL,
    booking_id     BIGINT UNIQUE,
    rate_id        BIGINT,
    start_time     TIMESTAMP NOT NULL,
    end_time       TIMESTAMP,
    kwh_used       NUMERIC(10, 3) NOT NULL DEFAULT 0 CHECK (kwh_used >= 0),
    session_status VARCHAR(15) NOT NULL CHECK (session_status IN ('In_Progress', 'Completed')),
    total_bill     NUMERIC(12, 2) CHECK (total_bill >= 0),
    CONSTRAINT chk_session_times CHECK (end_time IS NULL OR end_time > start_time),
    CONSTRAINT chk_completed_session CHECK (
        session_status <> 'Completed'
        OR (end_time IS NOT NULL AND rate_id IS NOT NULL AND total_bill IS NOT NULL)
    ),
    CONSTRAINT fk_session_account
        FOREIGN KEY (account_id) REFERENCES User_Account (account_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_session_port
        FOREIGN KEY (port_id) REFERENCES Charging_Port (port_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_session_booking
        FOREIGN KEY (booking_id) REFERENCES Booking (booking_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    CONSTRAINT fk_session_rate
        FOREIGN KEY (rate_id) REFERENCES Pricing_Rate (rate_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

CREATE TABLE Payment (
    payment_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    session_id       BIGINT NOT NULL,
    amount           NUMERIC(12, 2) NOT NULL CHECK (amount >= 0),
    payment_method   VARCHAR(20) NOT NULL CHECK (payment_method IN ('Cash', 'Card', 'Online')),
    payment_datetime TIMESTAMP,
    payment_status   VARCHAR(15) NOT NULL CHECK (payment_status IN ('Pending', 'Paid', 'Failed', 'Refunded')),
    CONSTRAINT fk_payment_session
        FOREIGN KEY (session_id) REFERENCES Charging_Session (session_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

CREATE TABLE Maintenance_Log (
    maintenance_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    port_id        BIGINT NOT NULL,
    admin_id       BIGINT NOT NULL,
    problem_note   VARCHAR(300) NOT NULL,
    reported_at    TIMESTAMP NOT NULL,
    resolved_at    TIMESTAMP,
    CONSTRAINT chk_maintenance_dates CHECK (resolved_at IS NULL OR resolved_at > reported_at),
    CONSTRAINT fk_maint_port
        FOREIGN KEY (port_id) REFERENCES Charging_Port (port_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_maint_admin
        FOREIGN KEY (admin_id) REFERENCES Admin (account_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

CREATE TABLE Station_Schedule (
    schedule_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    station_id   BIGINT NOT NULL,
    day_of_week  SMALLINT NOT NULL CHECK (day_of_week BETWEEN 0 AND 6),
    opening_time TIME,
    closing_time TIME,
    is_closed    BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT uq_schedule_station_day UNIQUE (station_id, day_of_week),
    CONSTRAINT chk_schedule_hours CHECK (
        (is_closed = TRUE AND opening_time IS NULL AND closing_time IS NULL)
        OR (is_closed = FALSE AND opening_time IS NOT NULL AND closing_time IS NOT NULL AND closing_time > opening_time)
    ),
    CONSTRAINT fk_schedule_station
        FOREIGN KEY (station_id) REFERENCES Charging_Station (station_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);
