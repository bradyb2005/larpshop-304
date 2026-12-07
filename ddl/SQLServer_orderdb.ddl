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

INSERT INTO category(categoryName) VALUES ('LarpTech');
INSERT INTO category(categoryName) VALUES ('LarpFlexes');
INSERT INTO category(categoryName) VALUES ('LarpFashion');
INSERT INTO category(categoryName) VALUES ('LarpIQ');
INSERT INTO category(categoryName) VALUES ('LarpHome');

-- Category 1: LarpTech (looks like $5,000 of cutting-edge gear; contains zero circuitry)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPhone Pro Max', 1, 19.99, 95, 'Weighted natural-titanium-look chassis with a triple-lens camera bump and a glossy black screen that never turns on. Looks like you are ignoring 14 texts from your VC investor. Engineered to sit face-down next to your iced latte.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPods Max v3', 1, 24.99, 93, 'Anodized aluminum-finish over-ear cups with a breathable mesh canopy and zero Bluetooth chip. Left cup plays faint white noise; right cup is packed with acoustic foam.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpVision Pro Spatial Headset', 1, 49.99, 96, 'Curved laminated-glass front visor with a braided knit solo-band. Inside is completely opaque plastic with a printed sticker of floating app windows for pinching empty air in cafes.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpStudio Monolith Speakers (Pair)', 1, 34.99, 89, 'Matte-black minimalist studio monitors with copper-colored woofer cones and dome tweeters. Hollow MDF blocks with zero drivers. Makes any dorm desk look like a mastering suite.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpBook Pro 16" (Hollow Chassis)', 1, 39.99, 94, 'Space-black aluminum shell with a full backlit-look keyboard and a glossy black screen that is permanently "just rebooting." Weighs 6 ounces; contains zero motherboard.');

-- Category 2: LarpFlexes (status symbols for bars, valets, and first dates)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpKey AMB-GT Fob (No Car Included)', 2, 18.99, 97, 'Brushed zinc-alloy key fob with three convincing rubber buttons and a stitched black leather loop with a crested metal tab. Unlocks zero vehicles.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpCard Obsidian Centurian ($0.00 Limit)', 2, 14.99, 99, 'Heavy brushed-metal credit card that makes an expensive clink when dropped on a bar counter. Permanently pre-declined.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPass Platinum VIP Tour Lanyard', 2, 12.99, 86, 'Holographic "ALL ACCESS / VIP / GUEST" pass on a black woven strap printed with gold ALL ACCESS lettering. Designed to hang casually out of your jacket pocket at concerts.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpTag Gulfstreem Charter Bag Tags (2-Pack)', 2, 11.99, 84, 'One navy PRIVATE AVIATION tag with gold-foil wings and one black PRIORITY tag, both in pebbled vegan leather with brass buckles. For your thrifted canvas duffel bag.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpWatch Royal Oaf Tourbillon', 2, 34.99, 95, 'Yellow-gold-tone case and bracelet with a fluted bezel, champagne dial and date window. The tourbillon is purely in the name. Permanently frozen at roughly 10:10, the most photogenic time of day.');

-- Category 3: LarpFashion (designer silhouettes on a fast-food budget)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpChain 18mm Hollow Foam-Core Cuban Link', 3, 19.99, 90, 'Massive heavyweight gold-plated look, lighter than a feather. Electroplating lasts approximately four hours in humid weather.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpLoafers Cardboard-Sole Patent Dress Shoes', 3, 34.99, 89, 'Mirror-shine Italian silhouette on top; compressed paperboard soles underneath. Strictly for dry indoor flexing.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpBelt "Gukki" Reversible Monogram Strap', 3, 21.99, 87, 'Sleek black bonded-cardboard "leather" with a brushed-silver buckle. The monogram is printed on the inside, where nobody will ever see it. Guaranteed to crease if you sit down too fast.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpShades Titanium Rimless Designer Frames', 3, 16.99, 92, 'Ultra-thin silver wire temples with rimless pale-blue tinted plastic lenses. Zero UV protection, maximum red-carpet paparazzi energy.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpTote "The Tote Bag" Canvas Carryall', 3, 18.99, 85, 'Structured natural canvas tote with bold "THE TOTE BAG" lettering, so everyone knows it is a designer tote bag. Spoiler: the designer is us.');

-- Category 4: LarpIQ (look like a tortured philosopher or tenured professor)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpChess Mid-Game "Grandmaster" Board', 4, 26.99, 91, 'Wooden chessboard with pieces glued permanently into move 34 of a famous 1972 match so guests think you paused a high-level game.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpTome "Purely Theoretical" Hollow Hardcover', 4, 18.99, 94, 'Heavy black cloth-bound hardcover of "Purely Theoretical" by Parker Leaf, complete with gold-foil spine. Nobody has ever read it, including the author. Hollowed interior holds snacks, a phone charger, or your actual comic book.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpSpecs Tortoiseshell Architect Frames', 4, 15.99, 88, 'Zero-prescription clear glass lenses with blue-tint anti-reflective coating for squinting thoughtfully at restaurant menus.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpDegree Collegium Simulacri Framed Doctorate', 4, 24.99, 85, 'Mahogany-framed, gold-sealed Doctor Philosophiae in Rebus Inanibus from the prestigious Collegium Simulacri, certifying a Doctorate in Pointless Things with a concentration in Simulated Depth. Conferred without research, defense, or review. Write your own name on the line.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPen Dried-Ink Vintage Brass Fountain Pen', 4, 13.99, 93, 'Heavyweight engraved nib that looks distinguished clipped to a notebook; internal ink sac has been petrified since 1998.');

-- Category 5: LarpHome (stage a luxury penthouse inside a 400 sq. ft. dorm)
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpChair Cardboard Mid-Century Lounge Chair', 5, 44.99, 91, 'Full-size mid-century-style lounge chair, tufted cushions and all, built entirely from corrugated cardboard. Engineered to sit in the background corner of your Zoom calls. Do not sit in it.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpCellar Empty Bottle Trio', 5, 27.99, 94, 'Three rinsed green glass bottles with ornate gold labels in a script so fancy nobody can read it, which is the point. Ready to display on top of your mini-fridge. Not affiliated with any real champagne house or vineyard.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpMarble Peel-and-Stick Countertop Sheet', 5, 14.99, 87, 'Adhesive Carrara marble vinyl to turn a scarred dorm desk into an upscale flat-lay photo backdrop in 30 seconds.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpDecanter Crystal Carafe (Grape Juice)', 5, 23.99, 92, 'Heavy cut-glass decanter pre-filled with $3 Concord grape juice that looks like a $400 1982 vintage.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('Literally a Green Screen', 5, 100.00, 100, 'Make your own larp with this revolutionary LarpShop approved technology.');
INSERT product(productName, categoryId, productPrice, believability, productDesc) VALUES ('LarpPlant Never-Dies Faux Rubber Plant', 5, 29.99, 90, 'Glossy plastic rubber plant in a matte stone-look pot. Needs zero water, zero sunlight, and zero commitment. Arrives pre-dusted so it looks like you have been keeping it alive for years.');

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
UPDATE product SET productImageURL = 'img/larpiq_chess.jpeg' WHERE productId = 16;
UPDATE product SET productImageURL = 'img/larpiq_book.jpeg' WHERE productId = 17;
UPDATE product SET productImageURL = 'img/larpiq_glasses.jpeg' WHERE productId = 18;
UPDATE product SET productImageURL = 'img/larpiq_degree.jpeg' WHERE productId = 19;
UPDATE product SET productImageURL = 'img/larpiq_pen.jpeg' WHERE productId = 20;
UPDATE product SET productImageURL = 'img/larphome_chair.jpeg' WHERE productId = 21;
UPDATE product SET productImageURL = 'img/larphome_bottles.jpeg' WHERE productId = 22;
UPDATE product SET productImageURL = 'img/larphome_marble.jpeg' WHERE productId = 23;
UPDATE product SET productImageURL = 'img/larphome_decanter.jpeg' WHERE productId = 24;
UPDATE product SET productImageURL = 'img/larphome_greenscreen.jpeg' WHERE productId = 25;
UPDATE product SET productImageURL = 'img/larphome_plant.jpeg' WHERE productId = 26;

INSERT INTO warehouse(warehouseName) VALUES ('LarpShop Decoy Vault');
INSERT INTO warehouse(warehouseName) VALUES ('Overflow Storage Unit');
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (1, 1, 12, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (2, 1, 8, 24.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (3, 1, 4, 49.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (4, 1, 6, 34.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (5, 1, 10, 39.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (6, 1, 15, 18.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (7, 1, 20, 14.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (8, 1, 9, 12.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (9, 1, 11, 11.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (10, 1, 5, 34.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (11, 1, 14, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (12, 1, 3, 34.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (13, 1, 7, 21.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (14, 1, 16, 16.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (15, 1, 6, 18.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (16, 1, 4, 26.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (17, 1, 9, 18.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (18, 1, 13, 15.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (19, 1, 8, 24.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (20, 1, 10, 13.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (21, 1, 2, 44.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (22, 1, 5, 27.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (23, 1, 25, 14.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (24, 1, 6, 23.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (25, 1, 1, 100.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (26, 1, 7, 29.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (1, 2, 20, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (7, 2, 30, 14.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (11, 2, 10, 19.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (25, 2, 2, 100.00);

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
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 22, 2, 27.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 25, 3, 100.00);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (2, '2026-10-17 05:45:11', 130.94)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 11, 2, 19.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 13, 1, 21.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 17, 1, 18.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 19, 2, 24.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (5, '2026-10-15 10:25:55', 124.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 3, 1, 49.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 16, 1, 26.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 24, 2, 23.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (4, '2026-11-02 14:12:40', 89.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 21, 1, 44.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 23, 3, 14.99);

-- More recent orders so the admin sales charts have a trend to show
INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (1, '2026-11-10 11:02:00', 54.97)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 14, 1, 16.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 15, 2, 18.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (3, '2026-11-18 16:40:00', 81.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 5, 1, 39.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 20, 1, 13.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 18, 1, 15.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 9, 1, 11.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (5, '2026-11-27 20:15:00', 102.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 2, 1, 24.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 26, 1, 29.99)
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
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2026-10-26 11:05:00', 2, 19, 'My parents finally stopped asking when I''m going to graduate.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (3, '2026-10-22 08:20:00', 5, 3, 'Pinched the air in a cafe for an hour. A barista asked if I was okay.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2026-10-23 19:40:00', 5, 16, 'A guest tried to make a move. I said I was in the middle of a game. Nobody can ever know.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (4, '2026-11-05 13:10:00', 4, 21, 'Coworkers on Zoom keep complimenting my chair. I sit on a milk crate.');
