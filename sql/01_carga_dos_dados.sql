/*
  01 - Criação do banco e carga dos CSVs da Olist
  Fonte: Brazilian E-Commerce Public Dataset by Olist (Kaggle)

  Ajuste o caminho da pasta abaixo para onde os CSVs foram extraídos.
  Se o BULK INSERT der o erro 7301 (IID_IColumnsInfo), troque o
  ROWTERMINATOR de '0x0a' para '\n'.

  As tabelas são criadas por código, e não pelo assistente de importação
  do SSMS, para garantir os tipos de dados. O assistente gravou preços
  como float e CEPs como int, o que multiplicou a receita por 100 e
  apagou os zeros à esquerda dos CEPs.
*/

CREATE DATABASE Olist;
GO
USE Olist;
GO

CREATE TABLE orders (
    order_id                       nvarchar(50) NOT NULL PRIMARY KEY,
    customer_id                    nvarchar(50) NOT NULL,
    order_status                   nvarchar(50) NOT NULL,
    order_purchase_timestamp       datetime2    NOT NULL,
    order_approved_at              datetime2    NULL,
    order_delivered_carrier_date   datetime2    NULL,
    order_delivered_customer_date  datetime2    NULL,
    order_estimated_delivery_date  datetime2    NOT NULL
);

CREATE TABLE order_items (
    order_id             nvarchar(50)  NOT NULL,
    order_item_id        int           NOT NULL,
    product_id           nvarchar(50)  NOT NULL,
    seller_id            nvarchar(50)  NOT NULL,
    shipping_limit_date  datetime2     NOT NULL,
    price                decimal(10,2) NOT NULL,
    freight_value        decimal(10,2) NOT NULL,
    CONSTRAINT PK_order_items PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE sellers (
    seller_id               nvarchar(50)  NOT NULL PRIMARY KEY,
    seller_zip_code_prefix  nvarchar(10)  NOT NULL,
    seller_city             nvarchar(100) NOT NULL,
    seller_state            nvarchar(2)   NOT NULL
);

CREATE TABLE customers (
    customer_id               nvarchar(50)  NOT NULL PRIMARY KEY,
    customer_unique_id        nvarchar(50)  NOT NULL,
    customer_zip_code_prefix  nvarchar(10)  NOT NULL,
    customer_city             nvarchar(100) NOT NULL,
    customer_state            nvarchar(2)   NOT NULL
);

CREATE TABLE products (
    product_id                  nvarchar(50)  NOT NULL PRIMARY KEY,
    product_category_name       nvarchar(100) NULL,
    product_name_lenght         int NULL,   -- nome mantido como no arquivo original
    product_description_lenght  int NULL,
    product_photos_qty          int NULL,
    product_weight_g            int NULL,
    product_length_cm           int NULL,
    product_height_cm           int NULL,
    product_width_cm            int NULL
);

CREATE TABLE category_translation (
    product_category_name          nvarchar(100) NOT NULL PRIMARY KEY,
    product_category_name_english  nvarchar(100) NOT NULL
);

-- review_id não é único nesta base, por isso a tabela não tem chave primária
CREATE TABLE order_reviews (
    review_id                nvarchar(50)  NOT NULL,
    order_id                 nvarchar(50)  NOT NULL,
    review_score             int           NOT NULL,
    review_comment_title     nvarchar(200) NULL,
    review_comment_message   nvarchar(max) NULL,
    review_creation_date     datetime2     NOT NULL,
    review_answer_timestamp  datetime2     NOT NULL
);
GO

BULK INSERT orders FROM 'C:\OLIST\archive\olist_orders_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

BULK INSERT order_items FROM 'C:\OLIST\archive\olist_order_items_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

BULK INSERT sellers FROM 'C:\OLIST\archive\olist_sellers_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

BULK INSERT customers FROM 'C:\OLIST\archive\olist_customers_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

BULK INSERT products FROM 'C:\OLIST\archive\olist_products_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

BULK INSERT category_translation FROM 'C:\OLIST\archive\product_category_name_translation.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', CODEPAGE = '65001');

BULK INSERT order_reviews FROM 'C:\OLIST\archive\olist_order_reviews_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '\n', CODEPAGE = '65001');
GO
