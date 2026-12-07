BEGIN;

-- 1. Таблица категорий подписок
CREATE TABLE IF NOT EXISTS categories (
    category_id SERIAL PRIMARY KEY,
    name        VARCHAR(200) NOT NULL UNIQUE
);

-- 2. Основная таблица подписок
CREATE TABLE IF NOT EXISTS subscriptions (
    subscription_id SERIAL PRIMARY KEY,
    name            VARCHAR(200) NOT NULL,
    website_url     VARCHAR,
    access_link     VARCHAR,
    category_id     INTEGER NOT NULL REFERENCES categories(category_id)
                        ON UPDATE CASCADE ON DELETE RESTRICT,
    status          BOOLEAN NOT NULL DEFAULT TRUE
);

-- 3. Таблица тарифов и цен
CREATE TABLE IF NOT EXISTS subscription_price (
    price_id        SERIAL PRIMARY KEY,
    price           DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    valuta          VARCHAR(10) NOT NULL DEFAULT 'RUB',
    subscription_id INTEGER NOT NULL REFERENCES subscriptions(subscription_id)
                        ON UPDATE CASCADE ON DELETE CASCADE
);

-- 4. Таблица периодов действия подписок
CREATE TABLE IF NOT EXISTS subscription_period (
    period_id       SERIAL PRIMARY KEY,
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    active_period   BOOLEAN NOT NULL DEFAULT TRUE,
    notes           VARCHAR,
    subscription_id INTEGER NOT NULL REFERENCES subscriptions(subscription_id)
                        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_period_dates CHECK (end_date >= start_date)
);

-- 5. Таблица истории платежей
CREATE TABLE IF NOT EXISTS pay (
    pay_id          SERIAL PRIMARY KEY,
    pay_date        DATE NOT NULL DEFAULT CURRENT_DATE,
    sum             DECIMAL(10,2) NOT NULL CHECK (sum >= 0),
    notes           VARCHAR,
    subscription_id INTEGER NOT NULL REFERENCES subscriptions(subscription_id)
                        ON UPDATE CASCADE ON DELETE CASCADE
);

-- 6. Индексы для ускорения JOIN и фильтрации
CREATE INDEX IF NOT EXISTS idx_subscriptions_category ON subscriptions(category_id);
CREATE INDEX IF NOT EXISTS idx_price_subscription_id ON subscription_price(subscription_id);
CREATE INDEX IF NOT EXISTS idx_period_subscription_id ON subscription_period(subscription_id);
CREATE INDEX IF NOT EXISTS idx_pay_subscription_id ON pay(subscription_id);
CREATE INDEX IF NOT EXISTS idx_pay_date ON pay(pay_date);

-- 7. Представление для получения актуальных активных подписок
CREATE OR REPLACE VIEW v_active_subscriptions AS
SELECT 
    s.subscription_id,
    s.name,
    s.website_url,
    s.access_link,
    c.name AS category_name,
    sp.price,
    sp.valuta,
    per.start_date,
    per.end_date
FROM subscriptions s
JOIN categories c ON c.category_id = s.category_id
LEFT JOIN subscription_price sp ON sp.subscription_id = s.subscription_id
LEFT JOIN subscription_period per ON per.subscription_id = s.subscription_id
     AND per.active_period = TRUE
WHERE s.status = TRUE;

COMMIT;
