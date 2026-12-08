IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'orders')
BEGIN
  CREATE DATABASE orders;
END;
go

USE orders;
go

DROP TABLE IF EXISTS cartitem;
DROP TABLE IF EXISTS review;
DROP TABLE IF EXISTS shipment;
DROP TABLE IF EXISTS productinventory;
DROP TABLE IF EXISTS warehouse;
DROP TABLE IF EXISTS orderproduct;
DROP TABLE IF EXISTS incart;
DROP TABLE IF EXISTS product;
DROP TABLE IF EXISTS category;
DROP TABLE IF EXISTS ordersummary;
DROP TABLE IF EXISTS paymentmethod;
DROP TABLE IF EXISTS customer;
go

CREATE TABLE customer (
    customerId          INT IDENTITY,
    firstName           VARCHAR(40),
    lastName            VARCHAR(40),
    email               VARCHAR(50),
    phonenum            VARCHAR(20),
    address             VARCHAR(50),
    city                VARCHAR(40),
    state               VARCHAR(20),
    postalCode          VARCHAR(20),
    country             VARCHAR(40),
    userid              VARCHAR(20),
    password            VARCHAR(30),
    isAdmin             BIT NOT NULL DEFAULT 0,
    PRIMARY KEY (customerId)
);

CREATE TABLE paymentmethod (
    paymentMethodId     INT IDENTITY,
    paymentType         VARCHAR(20),
    paymentNumber       VARCHAR(30),
    paymentExpiryDate   DATE,
    customerId          INT,
    PRIMARY KEY (paymentMethodId),
    FOREIGN KEY (customerId) REFERENCES customer(customerid)
        ON UPDATE CASCADE ON DELETE CASCADE 
);

CREATE TABLE ordersummary (
    orderId             INT IDENTITY,
    orderDate           DATETIME,
    totalAmount         DECIMAL(10,2),
    shiptoAddress       VARCHAR(50),
    shiptoCity          VARCHAR(40),
    shiptoState         VARCHAR(20),
    shiptoPostalCode    VARCHAR(20),
    shiptoCountry       VARCHAR(40),
    customerId          INT,
    PRIMARY KEY (orderId),
    FOREIGN KEY (customerId) REFERENCES customer(customerid)
        ON UPDATE CASCADE ON DELETE CASCADE 
);

CREATE TABLE category (
    categoryId          INT IDENTITY,
    categoryName        VARCHAR(50),    
    categoryDesc        VARCHAR(200),   -- shown in the shop banner when the category is selected
    PRIMARY KEY (categoryId)
);

CREATE TABLE product (
    productId           INT IDENTITY,
    productName         VARCHAR(80),
    productPrice        DECIMAL(10,2),
    productImageURL     VARCHAR(100),
    productImage        VARBINARY(MAX),
    productDesc         VARCHAR(1000),
    categoryId          INT,
    believability       INT CHECK (believability BETWEEN 0 AND 100),
    PRIMARY KEY (productId),
    FOREIGN KEY (categoryId) REFERENCES category(categoryId)
);

CREATE TABLE orderproduct (
    orderId             INT,
    productId           INT,
    quantity            INT,
    price               DECIMAL(10,2),  
    PRIMARY KEY (orderId, productId),
    FOREIGN KEY (orderId) REFERENCES ordersummary(orderId)
        ON UPDATE CASCADE ON DELETE NO ACTION,
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE NO ACTION
);

CREATE TABLE incart (
    orderId             INT,
    productId           INT,
    quantity            INT,
    price               DECIMAL(10,2),  
    PRIMARY KEY (orderId, productId),
    FOREIGN KEY (orderId) REFERENCES ordersummary(orderId)
        ON UPDATE CASCADE ON DELETE NO ACTION,
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE NO ACTION
);

CREATE TABLE warehouse (
    warehouseId         INT IDENTITY,
    warehouseName       VARCHAR(30),    
    PRIMARY KEY (warehouseId)
);

CREATE TABLE shipment (
    shipmentId          INT IDENTITY,
    shipmentDate        DATETIME,   
    shipmentDesc        VARCHAR(100),   
    warehouseId         INT, 
    orderId             INT NULL,
    PRIMARY KEY (shipmentId),
    FOREIGN KEY (warehouseId) REFERENCES warehouse(warehouseId)
        ON UPDATE CASCADE ON DELETE NO ACTION,
    FOREIGN KEY (orderId) REFERENCES ordersummary(orderId)
        ON UPDATE NO ACTION ON DELETE NO ACTION
);

CREATE TABLE productinventory ( 
    productId           INT,
    warehouseId         INT,
    quantity            INT,
    price               DECIMAL(10,2),  
    PRIMARY KEY (productId, warehouseId),   
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE NO ACTION,
    FOREIGN KEY (warehouseId) REFERENCES warehouse(warehouseId)
        ON UPDATE CASCADE ON DELETE NO ACTION
);

CREATE TABLE review (
    reviewId            INT IDENTITY,
    reviewRating        INT,
    reviewDate          DATETIME,   
    customerId          INT,
    productId           INT,
    reviewComment       VARCHAR(1000),          
    PRIMARY KEY (reviewId),
    CONSTRAINT UQ_review_customer_product UNIQUE (customerId, productId),
    CHECK (reviewRating BETWEEN 1 AND 5),
    FOREIGN KEY (customerId) REFERENCES customer(customerId)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- Saved shopping cart: keeps a logged-in customer's cart between sessions.
CREATE TABLE cartitem (
    customerId          INT,
    productId           INT,
    quantity            INT CHECK (quantity > 0),
    addedDate           DATETIME DEFAULT GETDATE(),
    PRIMARY KEY (customerId, productId),
    FOREIGN KEY (customerId) REFERENCES customer(customerId)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- =====================================================================
-- LarpShop data: satirical "flex props" that look expensive and aren't.
-- believability = how convincing the item looks (0-100%).
-- =====================================================================

INSERT INTO category(categoryName, categoryDesc) VALUES ('LarpTech', 'All the gear, none of the circuits. Nothing turns on, so the battery never dies.');
INSERT INTO category(categoryName, categoryDesc) VALUES ('LarpFlexes', 'Status symbols for people who haven''t made it yet. Flash them fast and change the subject.');
INSERT INTO category(categoryName, categoryDesc) VALUES ('LarpFashion', 'Designer looks without the designer price. Avoid rain, sitting down quickly and close inspection.');
INSERT INTO category(categoryName, categoryDesc) VALUES ('LarpIQ', 'No exams or studies needed. Look intelligent for a low price.');
INSERT INTO category(categoryName, categoryDesc) VALUES ('LarpHome', 'Turn a 400 sq. ft. dorm into a penthouse. Just don''t let anyone touch anything.');

-- Category 1: LarpTech (looks like $5,000 of cutting-edge gear; contains zero circuitry)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPhone Pro Max', 1, 19.99, 95, 'Titanium-look phone with a big three-lens camera bump. The screen never turns on, so keep it face down next to your coffee and let people assume you''re busy.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPods Max v3', 1, 24.99, 93, 'Over-ear headphones with aluminum-look cups and a mesh headband. No Bluetooth, no battery, no sound. Great for pretending you can''t hear someone.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpVision Pro Spatial Headset', 1, 49.99, 96, 'Curved glass visor and a knit head strap. Inside there''s a sticker of app windows, so you can pinch at the air in a cafe like everyone else.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpStudio Monolith Speakers (Pair)', 1, 29.99, 89, 'A pair of matte black studio monitors with copper-colored cones. They''re hollow boxes with nothing inside, but your desk will look like a recording studio.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpBook Pro 16" (Hollow Chassis)', 1, 39.99, 94, 'Space black shell, full keyboard, glossy black screen. If anyone asks, it''s updating. Weighs about 6 ounces because there''s nothing in it.');

-- Category 2: LarpFlexes (status symbols for bars, valets, and first dates)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpKey AMB-GT Fob (No Car Included)', 2, 18.99, 97, 'Metal key fob with three rubber buttons and a stitched leather loop. Toss it on the table at dinner. It doesn''t open any car.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpCard Obsidian Centurian ($0.00 Limit)', 2, 3.49, 99, 'Heavy brushed metal card that makes the right sound when you drop it on a bar. It gets declined every time.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPass Platinum VIP Tour Lanyard', 2, 3.99, 86, 'Holographic ALL ACCESS / VIP pass on a black strap with gold lettering. Let it hang out of your jacket pocket at the next concert.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpTag Gulfstreem Charter Bag Tags (2-Pack)', 2, 11.99, 84, 'Two leather bag tags with brass buckles: a navy PRIVATE AVIATION one with gold wings and a black PRIORITY one. Clip them on your duffel and hope nobody asks which jet.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpWatch Royal Oaf Tourbillon', 2, 34.99, 95, 'Gold-tone case and bracelet, fluted bezel, champagne dial, date window. It''s stuck at 10:10 forever, which honestly looks best in photos. The tourbillon is just part of the name.');

-- Category 3: LarpFashion (designer silhouettes on a fast-food budget)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpChain 18mm Hollow Foam-Core Cuban Link', 3, 19.99, 90, 'Huge gold-look Cuban link that weighs almost nothing because it''s foam inside. The plating holds up for about four hours if it''s humid out.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpLoafers Cardboard-Sole Patent Dress Shoes', 3, 34.99, 89, 'Shiny patent loafers on top, pressed cardboard on the bottom. Indoors only. Do not step in a puddle.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpBelt "Gukki" Reversible Monogram Strap', 3, 6.99, 87, 'Black "leather" belt (it''s bonded cardboard) with a brushed silver buckle. The monogram is printed on the inside where nobody will see it. Sit down slowly.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpShades Titanium Rimless Designer Frames', 3, 16.99, 92, 'Thin silver rimless frames with pale blue lenses. No UV protection at all, but they look great in photos.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpTote "The Tote Bag" Canvas Carryall', 3, 18.99, 85, 'Canvas tote that says THE TOTE BAG on the side, so everyone knows it''s a designer tote bag. We''re the designer.');

-- Category 4: LarpIQ (look like a tortured philosopher or tenured professor)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpTome "Purely Theoretical" Hollow Hardcover', 4, 5.99, 94, 'Thick black hardcover of "Purely Theoretical" by Parker Leaf with a gold spine. Nobody has read it, not even the author. It''s hollow, so you can keep snacks or a phone charger in it.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpSpecs Tortoiseshell Architect Frames', 4, 15.99, 88, 'Tortoiseshell frames with clear non-prescription lenses. Perfect for squinting at a menu like you''re thinking hard about it.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpDegree Collegium Simulacri Framed Doctorate', 4, 24.99, 85, 'Framed doctorate with a gold seal from the Collegium Simulacri: Doctor Philosophiae in Rebus Inanibus, which is a PhD in Pointless Things. No research, no defense, no committee. There''s a blank line for your name.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPen Dried-Ink Vintage Brass Fountain Pen', 4, 2.99, 93, 'Heavy engraved brass fountain pen that looks great clipped to a notebook. The ink dried up in 1998, so don''t try to sign anything.');

-- Category 5: LarpHome (stage a luxury penthouse inside a 400 sq. ft. dorm)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpChair Cardboard Mid-Century Lounge Chair', 5, 44.99, 91, 'Full-size mid-century lounge chair with tufted cushions, made completely out of cardboard. Put it in the background of your Zoom calls. Don''t sit in it.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpCellar Empty Bottle Trio', 5, 27.99, 94, 'Three empty green bottles with fancy gold labels nobody can read. Line them up on top of your mini fridge. Not from any real champagne house.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpMarble Peel-and-Stick Countertop Sheet', 5, 14.99, 87, 'Peel-and-stick Carrara marble vinyl. Takes about 30 seconds to turn a beat-up desk into a nice backdrop for photos.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('Literally a Green Screen', 5, 100.00, 100, 'Make your own larp with this revolutionary LarpShop approved technology.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPlant Never-Dies Faux Rubber Plant', 5, 14.99, 90, 'Plastic rubber plant in a stone-look pot. You never have to water it. It comes a little dusty so it looks like you''ve had it for years.');

-- Product images: files in shop/img/ named <category>_<item>.jpeg
UPDATE product SET productImageURL = 'img/larptech_phone.jpeg' WHERE productId = 1;
UPDATE product SET productImageURL = 'img/larptech_pods.jpeg' WHERE productId = 2;
UPDATE product SET productImageURL = 'img/larptech_vision.jpeg' WHERE productId = 3;
UPDATE product SET productImageURL = 'img/larptech_speakers.jpeg' WHERE productId = 4;
UPDATE product SET productImageURL = 'img/larptech_laptop.jpeg' WHERE productId = 5;
UPDATE product SET productImageURL = 'img/larpflexes_key.jpeg' WHERE productId = 6;
UPDATE product SET productImageURL = 'img/larpflexes_card.jpeg' WHERE productId = 7;
UPDATE product SET productImageURL = 'img/larpflexes_lanyard.jpeg' WHERE productId = 8;
UPDATE product SET productImageURL = 'img/larpflexes_tags.jpeg' WHERE productId = 9;
UPDATE product SET productImageURL = 'img/larpflexes_watch.jpeg' WHERE productId = 10;
UPDATE product SET productImageURL = 'img/larpfashion_chain.jpeg' WHERE productId = 11;
UPDATE product SET productImageURL = 'img/larpfashion_loafers.jpeg' WHERE productId = 12;
UPDATE product SET productImageURL = 'img/larpfashion_belt.jpeg' WHERE productId = 13;
UPDATE product SET productImageURL = 'img/larpfashion_shades.jpeg' WHERE productId = 14;
UPDATE product SET productImageURL = 'img/larpfashion_tote.jpeg' WHERE productId = 15;
UPDATE product SET productImageURL = 'img/larpiq_book.jpeg' WHERE productId = 16;
UPDATE product SET productImageURL = 'img/larpiq_glasses.jpeg' WHERE productId = 17;
UPDATE product SET productImageURL = 'img/larpiq_degree.jpeg' WHERE productId = 18;
UPDATE product SET productImageURL = 'img/larpiq_pen.jpeg' WHERE productId = 19;
UPDATE product SET productImageURL = 'img/larphome_chair.jpeg' WHERE productId = 20;
UPDATE product SET productImageURL = 'img/larphome_bottles.jpeg' WHERE productId = 21;
UPDATE product SET productImageURL = 'img/larphome_marble.jpeg' WHERE productId = 22;
UPDATE product SET productImageURL = 'img/larphome_greenscreen.jpeg' WHERE productId = 23;
UPDATE product SET productImageURL = 'img/larphome_plant.jpeg' WHERE productId = 24;

INSERT INTO warehouse(warehouseName) VALUES ('LarpShop Decoy Vault');
INSERT INTO warehouse(warehouseName) VALUES ('Overflow Storage Unit');
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (1, 1, 12, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (2, 1, 8, 24.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (3, 1, 4, 49.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (4, 1, 6, 29.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (5, 1, 10, 39.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (6, 1, 15, 18.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (7, 1, 20, 3.49);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (8, 1, 9, 3.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (9, 1, 11, 11.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (10, 1, 5, 34.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (11, 1, 14, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (12, 1, 3, 34.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (13, 1, 7, 6.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (14, 1, 16, 16.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (15, 1, 6, 18.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (16, 1, 9, 5.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (17, 1, 13, 15.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (18, 1, 8, 24.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (19, 1, 10, 2.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (20, 1, 2, 44.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (21, 1, 5, 27.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (22, 1, 25, 14.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (23, 1, 1, 100.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (24, 1, 7, 14.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (1, 2, 20, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (7, 2, 30, 3.49);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (11, 2, 10, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (23, 2, 2, 100.00);

INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Arnold', 'Anderson', 'a.anderson@gmail.com', '204-111-2222', '103 AnyWhere Street', 'Winnipeg', 'MB', 'R3X 45T', 'Canada', 'arnold' , '304Arnold!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Bobby', 'Brown', 'bobby.brown@hotmail.ca', '572-342-8911', '222 Bush Avenue', 'Boston', 'MA', '22222', 'United States', 'bobby' , '304Bobby!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Candace', 'Cole', 'cole@charity.org', '333-444-5555', '333 Central Crescent', 'Chicago', 'IL', '33333', 'United States', 'candace' , '304Candace!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Darren', 'Doe', 'oe@doe.com', '250-807-2222', '444 Dover Lane', 'Kelowna', 'BC', 'V1V 2X9', 'Canada', 'darren' , '304Darren!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Elizabeth', 'Elliott', 'engel@uiowa.edu', '555-666-7777', '555 Everwood Street', 'Iowa City', 'IA', '52241', 'United States', 'beth' , '304Beth!');
-- Administrator account (customerId 6): only isAdmin = 1 users can open the admin pages.
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password, isAdmin) VALUES ('Larp', 'Admin', 'admin@larpshop.example', '250-555-0100', '1 Decoy Drive', 'Kelowna', 'BC', 'V1V 1V7', 'Canada', 'admin', '304Admin!', 1);

-- Order 1 can be shipped: enough inventory for every item
DECLARE @orderId int
INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (1, '2026-10-15 10:25:55', 84.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 1, 1, 19.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 7, 2, 14.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 10, 1, 34.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (2, '2026-10-16 18:00:00', 56.97)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 6, 3, 18.99);

-- Order 3 cannot be shipped: only 1 green screen in stock, 3 ordered
INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (3, '2026-10-15 03:30:22', 355.98)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 21, 2, 27.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 23, 3, 100.00);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (2, '2026-10-17 05:45:11', 130.94)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 11, 2, 19.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 13, 1, 21.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 16, 1, 18.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 18, 2, 24.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (5, '2026-10-15 10:25:55', 49.99)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 3, 1, 49.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (4, '2026-11-02 14:12:40', 89.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 20, 1, 44.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 22, 3, 14.99);

-- More recent orders so the admin sales charts have a trend to show
INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (1, '2026-11-10 11:02:00', 54.97)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 14, 1, 16.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 15, 2, 18.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (3, '2026-11-18 16:40:00', 81.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 5, 1, 39.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 19, 1, 13.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 17, 1, 15.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 9, 1, 11.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (5, '2026-11-27 20:15:00', 102.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 2, 1, 24.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 24, 1, 29.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 4, 1, 34.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 8, 1, 12.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (4, '2026-12-01 09:30:00', 64.97)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 7, 2, 14.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 12, 1, 34.99);

-- Sample reviews
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2026-10-20 12:00:00', 1, 7, 'Dropped it on the bar, everyone went quiet. Got declined. Still 5 stars, very authentic.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (4, '2026-10-21 09:30:00', 1, 10, 'My date asked what time it was. It was 10:10. It is always 10:10.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2026-10-19 20:15:00', 2, 6, 'Valet tried to find my car for 40 minutes. Best night of my life.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (2, '2026-10-25 16:45:00', 2, 11, 'Walked outside in the rain and my chain turned green. Should have read the description.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2026-10-26 11:05:00', 2, 18, 'My parents finally stopped asking when I''m going to graduate.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (3, '2026-10-22 08:20:00', 5, 3, 'Pinched the air in a cafe for an hour. A barista asked if I was okay.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (4, '2026-11-05 13:10:00', 4, 20, 'Coworkers on Zoom keep complimenting my chair. I sit on a milk crate.');
