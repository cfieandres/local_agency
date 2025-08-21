

--********Qry 1 *********
-- Create a temporary table to store dynamic filter values
CREATE OR REPLACE TEMPORARY TABLE state_filter (state VARCHAR);
INSERT INTO state_filter VALUES ('WI'), ('NC'), ('TX'), ('CT'), ('TN'), ('CA'), ('AZ'), ('OK'), ('CO'), ('UT'),('OH'),('PA'),('VA');

--********Qry 2 *********
--###### STEP 1: Getting the list of Agencies from Google ##################
CREATE OR REPLACE TEMP TABLE agency_list_Google_parse AS
select
PLACE_ID,
NAME,
REPLACE(REPLACE(REPLACE(REPLACE(PHONE_NUMBER, '(', ''), ')', ''), ' ', ''), '-', '') PHONE_NUMBER,
ADDRESS,
ARRAY_SIZE(SPLIT(address, ',')) address_size,
TRIM(SPLIT_PART(address, ',', 1)) address_part1,
TRIM(SPLIT_PART(address, ',', 2)) address_part2,
TRIM(SPLIT_PART(address, ',', 3)) address_part3,
TRIM(SPLIT_PART(address, ',', 4)) address_part4,
TRIM(SPLIT_PART(address, ',', 5)) address_part5,
TRIM(SPLIT_PART(address, ',', 6)) address_part6,
LATITUDE,
LONGITUDE,
GOOGLEMAPS_URL,
TYPES,
CASE WHEN LOWER(TYPES) LIKE '%health%' THEN 'health'
     WHEN LOWER(TYPES) LIKE '%doctor%' THEN 'doctor'
     WHEN LOWER(TYPES) LIKE '%hospital%' THEN 'hospital'
     WHEN LOWER(TYPES) LIKE '%pharmacy%' THEN 'pharmacy'
     WHEN LOWER(TYPES) LIKE '%dentist%' THEN 'dentist'
     WHEN LOWER(TYPES) LIKE '%travel_agency%' THEN 'travel_agency'
     WHEN LOWER(TYPES) LIKE '%finance%' THEN 'finance'
     WHEN LOWER(TYPES) LIKE '%bank%' THEN 'bank'
     WHEN LOWER(TYPES) LIKE '%accounting%' THEN 'accounting' 
WHEN LOWER(TYPES) LIKE '%lawyer%' THEN 'lawyer'
     WHEN LOWER(TYPES) LIKE '%real_estate_agency%' THEN 'real_estate_agency'
     WHEN LOWER(TYPES) LIKE '%local_government_office%' THEN 'local_government_office' 
WHEN LOWER(TYPES) LIKE '%car_dealer%' THEN 'car_dealer' 
WHEN LOWER(TYPES) LIKE '%insurance_agency%' THEN 'insurance_agency' 
WHEN LOWER(TYPES) LIKE '%consultant%' THEN 'consultant' 
ELSE 'Others' END business_type
FROM AGENCY_LIST_ONLINE;

--********Qry 3 *********
CREATE OR REPLACE TABLE agency_list_Google AS
SELECT * FROM
(
SELECT DISTINCT
PLACEID PLACE_ID,
TITLE NAME,
PHONE PHONE_NUMBER,
--PHONEUNFORMATTED,
ADDRESS,
STREET Street_Address,
City,
CASE WHEN STATE = 'Utah' THEN 'UT'
WHEN STATE = 'Texas' THEN 'TX'
WHEN STATE = 'Colorado' THEN 'CO' 
WHEN STATE = 'Pennsylvania' THEN 'PA' 
WHEN STATE = 'Ohio' THEN 'OH' 
WHEN STATE = 'Louisiana' THEN 'LA' 
WHEN STATE = 'Virginia' THEN 'VA' 
ELSE state END State,
TO_VARCHAR(POSTALCODE) Zip,
REPLACE(REPLACE(REPLACE(UPPER(ADDRESS), ' ', ''),',',''),'United States','') FULL_ADDRESS_APIFY,
PARSE_JSON(location)['lat'] AS LATITUDE,
PARSE_JSON(location)['lng'] AS LONGITUDE,
URL GOOGLEMAPS_URL,
CATEGORYNAME,
--CID,
CLAIMTHISBUSINESS,
--COUNTRYCODE,
DESCRIPTION,
--FID,
ISADVERTISEMENT,
--PERMANENTLYCLOSED,
--RANK,
REVIEWSCOUNT,
SEARCHPAGEURL,
SEARCHSTRING,
--TEMPORARILYCLOSED,
TOTALSCORE rating,
WEBSITE
--select top 10 *
 FROM "DATA_LAKE"."BIA_ANALYTICS"."AGENCY_LIST_APIFY"
UNION ALL
SELECT DISTINCT
PLACE_ID,
NAME,
PHONE_NUMBER,
ADDRESS,
CASE WHEN address_size = 4 THEN address_part1
WHEN address_size = 5 THEN CONCAT(address_part1, ' ', address_part2)
WHEN address_size = 6 THEN CONCAT(address_part1, ' ', address_part2, ' ',address_part3) END Street_Address,
CASE WHEN address_size = 3 THEN address_part1
WHEN address_size = 4 THEN address_part2
WHEN address_size = 5 THEN address_part3
WHEN address_size = 6 THEN address_part4 END City,
CASE WHEN address_size = 3 THEN SPLIT_PART(address_part2, ' ', 1)
WHEN address_size = 4 THEN SPLIT_PART(address_part3, ' ', 1)
WHEN address_size = 5 THEN SPLIT_PART(address_part4, ' ', 1)
WHEN address_size = 6 THEN SPLIT_PART(address_part5, ' ', 1) END State,
CASE WHEN address_size = 3 THEN SPLIT_PART(address_part2, ' ', 2)
WHEN address_size = 4 THEN SPLIT_PART(address_part3, ' ', 2)
WHEN address_size = 5 THEN SPLIT_PART(address_part4, ' ', 2)
WHEN address_size = 6 THEN SPLIT_PART(address_part5, ' ', 2) END Zip, --
REPLACE(REPLACE(UPPER(ADDRESS), ' ', ''),',','') FULL_ADDRESS_Google,
LATITUDE, --
LONGITUDE, --
GOOGLEMAPS_URL
--TYPES
,business_type
,NULL CLAIMTHISBUSINESS,
NULL DESCRIPTION,
NULL ISADVERTISEMENT,
NULL REVIEWSCOUNT, --
NULL SEARCHPAGEURL,
NULL SEARCHSTRING,
NULL WEBSITE
from agency_list_Google_parse
--where place_id = 'ChIJz4PX588BTIYRu50gLuQ0wTA'
)
QUALIFY ROW_NUMBER() OVER(PARTITION BY PLACE_ID ORDER BY SEARCHSTRING) = 1



select * from AGENCY_PROFILER

--********Qry 4 *********
--###### STEP 2: Get the list of Agency from Discovery ##################
--select count(1) FROM DATA_LAKE.PUBLIC.DISCOVER_INSURANCEAGENTDATA 

CREATE OR REPLACE TEMP TABLE primary_address_DISCOVERY AS
SELECT DISTINCT
a.PRIMARY_ADDRESSID,
a.primary_address1,a.primary_address2,PRIMARY_STREETADDRESS, a.primary_city,a.primary_state,a.primary_zipcode,a.primary_zipcode4
--,USPSCERTIFIED_PRIMARYADDRESS	
,REPLACE(UPPER(CONCAT(IFNULL(primary_address1,''), IFNULL(primary_address2,''),IFNULL(primary_city,''),IFNULL(primary_state,''),IFNULL(primary_zipcode,''))),' ','') full_address_discovery, PRIMARY_GEOLOCATIONURL
--select top 10 * 
from DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSAGENT_SV a
--FROM DATA_LAKE.PUBLIC.DISCOVER_INSURANCEAGENTDATA a
WHERE primary_state IN (SELECT * FROM state_filter)
AND PRIMARY_ADDRESSTYPE = 'Business';


--********Qry 6 *********
--###### STEP 4: Validate the 3 data source from Discovery, google and SERP to identify the overlap #################

CREATE or replace TEMP TABLE tmp_google AS 
SELECT DISTINCT 
REPLACE(REPLACE(UPPER(CONCAT(ifnull(to_varchar(USPS_STANDARDIZED_FIRSTADDRESSLINE),''), ifnull(to_varchar(USPS_STANDARDIZED_SECONDADDRESSLINE), '') , ifnull(USPS_STANDARDIZED_CITY, ''), ifnull(USPS_STANDARDIZED_STATE, ''), ifnull(to_varchar(USPS_STANDARDIZED_ZIPCODE),''), 'USA')), ' ', ''), ',', '') full_address_google, 
b.PLACE_ID
,PLACE_TYPES
,IS_BUSINESS_ADDRESS
,IS_RESIDENTIAL_ADDRESS
,VALIDATION_GRANULARITY
,IS_ADDRESS_COMPLETE
,HAS_UNCONFIRMED_COMPONENTS
,HAS_INFERRED_COMPONENTS
,HAS_REPLACED_COMPONENTS
,FORMATTED_ADDRESS
,CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as street_number,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as street_address,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as sub_premise,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as city,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as state,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as zip,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as country,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as postal_code_suffix,
b.LATITUDE	
,b.LONGITUDE
,USPS_STANDARDIZED_FIRM
,USPS_STANDARDIZED_FIRSTADDRESSLINE
,USPS_STANDARDIZED_SECONDADDRESSLINE
,USPS_STANDARDIZED_CITY
,USPS_STANDARDIZED_STATE
,USPS_STANDARDIZED_ZIPCODE
,USPS_STANDARDIZED_ZIPCODE_EXTENSION
,USPS_DPV_CONFIRMATION
,USPS_DPV_CMRA
,USPS_ADDRESS_RECORDTYPE
,USPS_CASSPROCESSED
,FULL_ADDRESS
,RESPONSE_CODE
,RESPONSE
,a.PLACE_ID Google_Place_ID
,a.NAME Google_Name,
a.PHONE_NUMBER Google_Phone,
a.ADDRESS Google_Address,
a.STREET_ADDRESS Google_Street_Address,
a.CITY Google_City,
a.STATE Google_State,
a.ZIP Google_Zip,
--a.FULL_ADDRESS_GOOGLE,
a.LATITUDE Google_LATITUDE,
a.LONGITUDE Google_LONGITUDE,
a.GOOGLEMAPS_URL,
--a.TYPES Google_Types,
a.CATEGORYNAME Google_BUSINESS_TYPE,
a.CLAIMTHISBUSINESS
,a.DESCRIPTION
,a.ISADVERTISEMENT
,a.REVIEWSCOUNT
,a.SEARCHPAGEURL
,a.SEARCHSTRING
,a.WEBSITE
,CONCAT('https://maps.google.com/maps?q=', REPLACE(b.FORMATTED_ADDRESS, ' ', '+')) gmaps_url
-- select top 1 *
--select count(1), count(a.place_id), count(distinct a.place_id)
FROM AGENCY_LIST_GOOGLE a
 LEFT JOIN AGENCY_ADDRESS_VALIDATION b
    ON a.place_id = b.place_id OR a.FULL_ADDRESS_APIFY = b.FULL_ADDRESS
WHERE b.USPS_STANDARDIZED_STATE IN (SELECT * FROM state_filter)
AND b.IS_BUSINESS_ADDRESS = TRUE;


--********Qry 7 *********
--select top 10 * from tmp_discover
CREATE or replace TEMP TABLE tmp_discover AS 
SELECT 
DISTINCT 
a.PRIMARY_ADDRESSID
,a.FULL_ADDRESS_DISCOVERY,
a.PRIMARY_STREETADDRESS,
a.PRIMARY_ADDRESS1,
a.PRIMARY_ADDRESS2,
a.PRIMARY_CITY,
a.PRIMARY_STATE,
a.PRIMARY_ZIPCODE,
a.PRIMARY_ZIPCODE4,
a.PRIMARY_GEOLOCATIONURL
,PLACE_ID
,PLACE_TYPES
,IS_BUSINESS_ADDRESS
,IS_RESIDENTIAL_ADDRESS
,VALIDATION_GRANULARITY
,IS_ADDRESS_COMPLETE
,HAS_UNCONFIRMED_COMPONENTS
,HAS_INFERRED_COMPONENTS
,HAS_REPLACED_COMPONENTS
,FORMATTED_ADDRESS
,CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'street_number' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as street_number,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'route' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as street_address,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'subpremise' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as sub_premise,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'locality' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as city,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'administrative_area_level_1' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as state,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'postal_code' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as zip,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'country' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as country,
CASE WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_0, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_1, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_2, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_3, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_4, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_5, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_6, 1, 2), ',')
WHEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 0, 1), ',') = 'postal_code_suffix' THEN ARRAY_TO_STRING(ARRAY_SLICE(address_part_7, 1, 2), ',')
END as postal_code_suffix,
LATITUDE	
,LONGITUDE
,USPS_STANDARDIZED_FIRM
,USPS_STANDARDIZED_FIRSTADDRESSLINE
,USPS_STANDARDIZED_SECONDADDRESSLINE
,USPS_STANDARDIZED_CITY
,USPS_STANDARDIZED_STATE
,USPS_STANDARDIZED_ZIPCODE
,USPS_STANDARDIZED_ZIPCODE_EXTENSION
,USPS_DPV_CONFIRMATION
,USPS_DPV_CMRA
,USPS_ADDRESS_RECORDTYPE
,USPS_CASSPROCESSED
,FULL_ADDRESS
--select *
FROM primary_address_DISCOVERY a
LEFT JOIN AGENCY_ADDRESS_VALIDATION b
    ON a.FULL_ADDRESS_DISCOVERY = b.FULL_ADDRESS
WHERE b.IS_BUSINESS_ADDRESS = TRUE;


--select serp_state, USPS_STANDARDIZED_STATE, count(1)  FROM tmp_serp group by 1,2

--********Qry 9 *********
--###### STEP 5: Combining the three datasets to come up with a final list of Agency ##################
CREATE OR REPLACE TABLE agency_list_final AS
SELECT DISTINCT
CASE WHEN google.PLACE_ID IS NOT NULL THEN google.PLACE_ID ELSE discover.PLACE_ID END PLACE_ID
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.FULL_ADDRESS_GOOGLE ELSE discover.FULL_ADDRESS END FULL_ADDRESS
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.FORMATTED_ADDRESS ELSE discover.FORMATTED_ADDRESS END FORMATTED_ADDRESS
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.USPS_STANDARDIZED_FIRSTADDRESSLINE ELSE discover.USPS_STANDARDIZED_FIRSTADDRESSLINE END ADDRESS
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.USPS_STANDARDIZED_SECONDADDRESSLINE ELSE discover.USPS_STANDARDIZED_SECONDADDRESSLINE END ADDRESS_second_line
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.USPS_STANDARDIZED_CITY ELSE discover.USPS_STANDARDIZED_CITY END CITY
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.USPS_STANDARDIZED_STATE ELSE discover.USPS_STANDARDIZED_STATE END STATE
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.USPS_STANDARDIZED_ZIPCODE ELSE discover.USPS_STANDARDIZED_ZIPCODE END ZIP
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.GOOGLE_NAME END AGENCY_NAME
,COALESCE(google.GOOGLE_BUSINESS_TYPE, 'Undetermined') BUSINESS_TYPE
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.IS_BUSINESS_ADDRESS ELSE discover.IS_BUSINESS_ADDRESS END IS_BUSINESS_ADDRESS
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.IS_RESIDENTIAL_ADDRESS ELSE discover.IS_RESIDENTIAL_ADDRESS END IS_RESIDENTIAL_ADDRESS
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.latitude ELSE discover.Latitude END latitude
,CASE WHEN google.PLACE_ID IS NOT NULL THEN google.LONGITUDE ELSE discover.LONGITUDE END LONGITUDE
,google.GOOGLE_NAME
,google.GOOGLE_PHONE
,google.GOOGLEMAPS_URL	
,serp.RATING
,google.WEBSITE WEBSITE
,CASE WHEN google.PLACE_ID IS NOT NULL 
THEN CONCAT('https://maps.google.com/maps?q=', REPLACE(REPLACE(REPLACE(google.FORMATTED_ADDRESS, ', ', '+'), ' ', '+'),'-','+'))
WHEN serp.validation_PLACE_ID IS NOT NULL 
THEN CONCAT('https://maps.google.com/maps?q=', REPLACE(REPLACE(REPLACE(serp.FORMATTED_ADDRESS, ', ', '+'), ' ', '+'),'-','+')) 
ELSE CONCAT('https://maps.google.com/maps?q=', REPLACE(REPLACE(REPLACE(discover.FORMATTED_ADDRESS, ', ', '+'), ' ', '+'),'-','+')) END Geolocation_URL

,COALESCE(google.google_phone, serp.serp_PHONE) PRIMARY_PHONE
,CASE WHEN serp.SERP_PLACE_ID is not null then 1 else 0 end as NSA_key_word
,discover.PRIMARY_ADDRESSID
--select top 10 *
from tmp_google google
full outer join tmp_discover discover
    ON google.place_id = discover.place_id
    OR google.full_address_google = discover.FULL_ADDRESS_DISCOVERY
    OR upper(google.FORMATTED_ADDRESS) = upper(discover.FORMATTED_ADDRESS)
Full outer join tmp_SERP serp
    ON google.place_id = serp.validation_PLACE_ID OR google.GOOGLE_PLACE_ID = serp.validation_PLACE_ID
        OR discover.place_id = serp.validation_PLACE_ID
OR discover.FULL_ADDRESS_DISCOVERY = serp.serp_FULL_ADDRESS
OR google.full_address_google = serp.serp_FULL_ADDRESS
OR upper(google.FORMATTED_ADDRESS) = upper(serp.FORMATTED_ADDRESS) 
QUALIFY ROW_NUMBER() OVER(PARTITION BY CASE WHEN google.PLACE_ID IS NOT NULL THEN google.PLACE_ID WHEN serp.validation_PLACE_ID IS NOT NULL THEN serp.validation_PLACE_ID ELSE discover.PLACE_ID END ORDER BY LENGTH(COALESCE(google.GOOGLE_NAME, serp.TITLE,'')) DESC) = 1;


--********Qry 10 *********
CREATE OR REPLACE TEMP TABLE ageny_carrier AS
SELECT 
    primary_addressid,
    MAX(CASE WHEN rnk = 1 THEN carrier END) AS carrier_1,
    MAX(CASE WHEN rnk = 1 THEN carriergroup END) AS carrier_1_group,
    MAX(CASE WHEN rnk = 1 THEN carrier_type END) AS carrier_type_1,
    MAX(CASE WHEN rnk = 2 THEN carrier END) AS carrier_2,
    MAX(CASE WHEN rnk = 2 THEN carriergroup END) AS carrier_2_group,
    MAX(CASE WHEN rnk = 2 THEN carrier_type END) AS carrier_type_2,
    MAX(CASE WHEN rnk = 3 THEN carrier END) AS carrier_3,
    MAX(CASE WHEN rnk = 3 THEN carriergroup END) AS carrier_3_group,
    MAX(CASE WHEN rnk = 3 THEN carrier_type END) AS carrier_type_3,
    MAX(CASE WHEN rnk = 4 THEN carrier END) AS carrier_4,
    MAX(CASE WHEN rnk = 4 THEN carriergroup END) AS carrier_4_group,
    MAX(CASE WHEN rnk = 4 THEN carrier_type END) AS carrier_type_4,
    MAX(CASE WHEN rnk = 5 THEN carrier END) AS carrier_5,
    MAX(CASE WHEN rnk = 5 THEN carriergroup END) AS carrier_5_group,
    MAX(CASE WHEN rnk = 5 THEN carrier_type END) AS carrier_type_5,
    MAX(CASE WHEN rnk = 6 THEN carrier END) AS carrier_6,
    MAX(CASE WHEN rnk = 6 THEN carriergroup END) AS carrier_6_group,
    MAX(CASE WHEN rnk = 6 THEN carrier_type END) AS carrier_type_6,
    MAX(CASE WHEN rnk = 7 THEN carrier END) AS carrier_7,
    MAX(CASE WHEN rnk = 7 THEN carriergroup END) AS carrier_7_group,
    MAX(CASE WHEN rnk = 7 THEN carrier_type END) AS carrier_type_7,
    MAX(CASE WHEN rnk = 8 THEN carrier END) AS carrier_8,
    MAX(CASE WHEN rnk = 8 THEN carriergroup END) AS carrier_8_group,
    MAX(CASE WHEN rnk = 8 THEN carrier_type END) AS carrier_type_8,
    MAX(CASE WHEN rnk = 9 THEN carrier END) AS carrier_9,
    MAX(CASE WHEN rnk = 9 THEN carriergroup END) AS carrier_9_group,
    MAX(CASE WHEN rnk = 9 THEN carrier_type END) AS carrier_type_9,
    MAX(CASE WHEN rnk = 10 THEN carrier END) AS carrier_10,
    MAX(CASE WHEN rnk = 10 THEN carriergroup END) AS carrier_10_group,
    MAX(CASE WHEN rnk = 10 THEN carrier_type END) AS carrier_type_10
FROM
    (
    SELECT primary_addressid,  carriergroup, carrier, carrier_type, row_number() over(partition by primary_addressid order by qty DESC, CASE WHEN carrier_type = 'CAPTIVE' THEN 1 WHEN carrier_type = 'PREFERRED' THEN 2 WHEN carrier_type = 'HEALTH' THEN 3 ELSE 4 END) rnk 
    FROM    (
        select primary_addressid, CARRIER_GROUP_CLEANSE carriergroup, CARRIER_CLEANSE carrier, CARRIER_TYPE_bia CARRIER_TYPE, COUNT(DISTINCT a.NPN) as qty     
        FROM DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSCARRIER_SV a
        --DATA_LAKE.PUBLIC.DISCOVER_INSURANCECARRIERDATA a
        JOIN DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSAGENT_SV b
        --DATA_LAKE.PUBLIC.DISCOVER_INSURANCEAGENTDATA b
            ON a.NPN = b.NPN
        LEFT JOIN DATA_LAKE.BIA_ANALYTICS.LOCAL_AGENCY_CARRIER_MAPPING c
            ON UPPER(a.carriername) = UPPER(c.CARRIER_CLEANSE) OR UPPER(a.carriergroup) = UPPER(c.CARRIER_CLEANSE)
        WHERE primary_state IN (SELECT * FROM state_filter) AND (a.TERMINATIONDATE >= GETDATE() OR a.TERMINATIONDATE IS NULL)
        --AND primary_addressid = 2542271
        GROUP BY 1,2,3,4
        ) qry1
      )qry2
GROUP BY 1;

--select top 1 * from ageny_carrier
CREATE OR REPLACE TEMP TABLE carrier_list AS
select a.*, LISTAGG(distinct CARRIER_GROUP_CLEANSE, ', ') WITHIN GROUP (ORDER BY CARRIER_GROUP_CLEANSE) AS carrier_list, COUNT(distinct CARRIER_GROUP_CLEANSE) AS Carrier_count,
COUNT(distinct CASE WHEN CARRIER_TYPE_BIA = 'CAPTIVE' THEN CARRIER_GROUP_CLEANSE END) AS Carrier_captive_count,
COUNT(distinct CASE WHEN CARRIER_TYPE_BIA = 'HEALTH' THEN CARRIER_GROUP_CLEANSE END) AS Carrier_HEALTH_count,
COUNT(distinct CASE WHEN CARRIER_TYPE_BIA = 'LIFE' THEN CARRIER_GROUP_CLEANSE END) AS Carrier_LIFE_count,
COUNT(distinct CASE WHEN CARRIER_TYPE_BIA = 'PREFERRED' THEN CARRIER_GROUP_CLEANSE END) AS Carrier_PREFERRED_count,
COUNT(distinct CASE WHEN CARRIER_TYPE_BIA = 'OTHER' THEN CARRIER_GROUP_CLEANSE END) AS Carrier_OTHER_count
--select top 10 *
FROM ageny_carrier a
JOIN DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSAGENT_SV b ON a.PRIMARY_ADDRESSID = b.PRIMARY_ADDRESSID
JOIN DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSCARRIER_SV c ON c.NPN = b.NPN
LEFT JOIN DATA_LAKE.BIA_ANALYTICS.LOCAL_AGENCY_CARRIER_MAPPING d
    ON UPPER(c.carriername) = UPPER(d.CARRIER_CLEANSE) OR UPPER(c.carriergroup) = UPPER(d.CARRIER_CLEANSE)
WHERE primary_state IN (SELECT * FROM state_filter) AND (c.TERMINATIONDATE >= GETDATE() OR c.TERMINATIONDATE IS NULL)
        --AND primary_addressid = 2542271
GROUP BY a.PRIMARY_ADDRESSID, CARRIER_1,	CARRIER_1_GROUP,	CARRIER_TYPE_1,	CARRIER_2,	CARRIER_2_GROUP,	CARRIER_TYPE_2,	CARRIER_3,	CARRIER_3_GROUP,	CARRIER_TYPE_3,	CARRIER_4,	CARRIER_4_GROUP,	CARRIER_TYPE_4,	CARRIER_5, CARRIER_5_GROUP,	CARRIER_TYPE_5,	CARRIER_6, CARRIER_6_GROUP,	CARRIER_TYPE_6,	CARRIER_7,	CARRIER_7_GROUP, CARRIER_TYPE_7, CARRIER_8,	CARRIER_8_GROUP, CARRIER_TYPE_8,	CARRIER_9,	CARRIER_9_GROUP,	CARRIER_TYPE_9,	CARRIER_10,	CARRIER_10_GROUP,	CARRIER_TYPE_10																		


    
--********Qry 11 *********
--###### STEP 6: JOIN with Insurance_agents data to get the carrier appointment features  ##################
CREATE OR REPLACE TABLE agency_list_carrier AS
SELECT DISTINCT
a.PLACE_ID
,a.FULL_ADDRESS
,a.FORMATTED_ADDRESS
,a.ADDRESS
,a.ADDRESS_SECOND_LINE
,a.CITY
,a.STATE
,a.ZIP
,COALESCE(a.AGENCY_NAME, MAX(b.dbaname) OVER(PARTITION BY a.PLACE_ID), MAX(b.firmname) OVER(PARTITION BY a.PLACE_ID)) AGENCY_NAME
,a.GEOLOCATION_URL
,a.LATITUDE
,a.LONGITUDE
,a.RATING
,COALESCE(a.PRIMARY_PHONE, MAX(b.primary_phone) OVER(PARTITION BY a.PLACE_ID)) PRIMARY_PHONE
,f.carrier_1,
f.carrier_1_group,
f.carrier_type_1,
f.carrier_2,
f.carrier_2_group,
f.carrier_type_2,
f.carrier_3,
f.carrier_3_group,
f.carrier_type_3,
f.carrier_4,
f.carrier_4_group,
f.carrier_type_4,
f.carrier_5,
f.carrier_5_group,
f.carrier_type_5,
f.carrier_6,
f.carrier_6_group,
f.carrier_type_6,
f.carrier_7,
f.carrier_7_group,
f.carrier_type_7,
f.carrier_8,
f.carrier_8_group,
f.carrier_type_8,
f.carrier_9,
f.carrier_9_group,
f.carrier_type_9,
f.carrier_10,
f.carrier_10_group,
f.carrier_type_10,
f.carrier_list,
f.CARRIER_COUNT,
f.CARRIER_CAPTIVE_COUNT cnt_CAPTIVE_carrier,
f.CARRIER_HEALTH_COUNT cnt_HEALTH_carrier,
f.CARRIER_LIFE_COUNT cnt_LIFE_carrier,
f.CARRIER_PREFERRED_COUNT cnt_PREFERRED_carrier,
f.CARRIER_OTHER_COUNT cnt_OTHER_carrier,
1 AS Office_Count
,COUNT(DISTINCT b.NPN) OVER(PARTITION BY a.PLACE_ID) cnt_agents
,COUNT(DISTINCT CASE WHEN licensetype IN ('Casualty','Property','Personal Lines','Consultant - Casualty','Consultant - Property','Limited Lines - Casualty','Limited Lines - Property') THEN b.NPN END) OVER(PARTITION BY a.PLACE_ID) cnt_PnC_licensed
,COUNT(DISTINCT CASE WHEN lower(licensetype) LIKE '%life%' THEN b.NPN END) OVER(PARTITION BY a.PLACE_ID) cnt_life_licensed
,COUNT(DISTINCT CASE WHEN lower(licensetype) LIKE '%health%' THEN b.NPN END) OVER(PARTITION BY a.PLACE_ID) cnt_health_licensed
,MIN_BY(b.fullname, IFNULL(EARLIESTAPPOINTMENTDATE, '2060-01')) OVER(PARTITION BY a.PLACE_ID) fullname
,MIN_BY(b.firstname, IFNULL(EARLIESTAPPOINTMENTDATE, '2060-01')) OVER(PARTITION BY a.PLACE_ID) firstname
,MIN_BY(b.middlename, IFNULL(EARLIESTAPPOINTMENTDATE, '2060-01')) OVER(PARTITION BY a.PLACE_ID) middlename
,MIN_BY(b.lastname, IFNULL(EARLIESTAPPOINTMENTDATE, '2060-01')) OVER(PARTITION BY a.PLACE_ID) lastname
,LISTAGG(distinct SPLIT_PART(SPLIT_PART(EMAIL_BUSINESSTYPE,'@',2),'.',1), ' | ') WITHIN GROUP (ORDER BY SPLIT_PART(SPLIT_PART(EMAIL_BUSINESSTYPE,'@',2),'.',1)) OVER(PARTITION BY a.PLACE_ID) AS email_domain_list
,LISTAGG(distinct dbaname, ' | ') WITHIN GROUP (ORDER BY dbaname) OVER(PARTITION BY a.PLACE_ID) AS dbaname_list
,LISTAGG(distinct firmname, ' | ') WITHIN GROUP (ORDER BY firmname)  OVER(PARTITION BY a.PLACE_ID) AS firmname_list
,LISTAGG(distinct COALESCE(a.website, b.website), ' | ') WITHIN GROUP (ORDER BY  COALESCE(a.website, b.website))  OVER(PARTITION BY a.PLACE_ID) AS website_list
FROM AGENCY_LIST_FINAL a
LEFT JOIN DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSAGENT_SV b ON a.PRIMARY_ADDRESSID = b.PRIMARY_ADDRESSID
LEFT JOIN DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSLICENSE_SV c ON b.npn = c.npn
LEFT JOIN DISCOVERYDATA_CONFIE_DATAFEED_SHARE.DATAFEED_SHARED_SCHEMA.INSCARRIER_SV d ON b.npn = d.npn AND (d.TERMINATIONDATE >= GETDATE() OR d.TERMINATIONDATE IS NULL)
--LEFT JOIN DATA_LAKE.BIA_ANALYTICS.LOCAL_AGENCY_CARRIER_MAPPING e ON d.carriername = e.carrier
LEFT JOIN carrier_list f ON a.PRIMARY_ADDRESSID = f.PRIMARY_ADDRESSID


--********Qry 12 *********
--###### STEP 7:  final list of Agency ##################

CREATE OR REPLACE TABLE agency_list_carrier_map AS
SELECT 
PLACE_ID
,FULL_ADDRESS
,FORMATTED_ADDRESS
,ADDRESS
,ADDRESS_SECOND_LINE
,CITY
,STATE
,ZIP
,AGENCY_NAME
,GEOLOCATION_URL
,LATITUDE
,LONGITUDE
--,WEBSITE
,rating
--,IS_OPEN_ON_WEEKENDS
,REPLACE(PRIMARY_PHONE, '-', '') PRIMARY_PHONE
,carrier_1,
carrier_1_group,
carrier_type_1,
carrier_2,
carrier_2_group,
carrier_type_2,
carrier_3,
carrier_3_group,
carrier_type_3,
carrier_4,
carrier_4_group,
carrier_type_4,
carrier_5,
carrier_5_group,
carrier_type_5,
carrier_6,
carrier_6_group,
carrier_type_6,
carrier_7,
carrier_7_group,
carrier_type_7,
carrier_8,
carrier_8_group,
carrier_type_8,
carrier_9,
carrier_9_group,
carrier_type_9,
carrier_10,
carrier_10_group,
carrier_type_10,
carrier_list,
CARRIER_COUNT
,cnt_CAPTIVE_CARRIER CAPTIVE_CARRIER_CNT
,cnt_HEALTH_CARRIER HEALTH_CARRIER_CNT
,cnt_LIFE_CARRIER LIFE_CARRIER_CNT
,cnt_PREFERRED_CARRIER PREFERRED_CARRIER_CNT
,cnt_OTHER_CARRIER OTHER_CARRIER_CNT
,Office_Count
,cnt_agents
,cnt_PNC_LICENSED PNCLICENSEAGENT_CNT
,cnt_LIFE_LICENSED LIFELICENSEAGENT_CNT
,cnt_HEALTH_LICENSED HEALTHLICENSEAGENT_CNT
,FULLNAME
--,EMAIL_BUSINESSTYPE
,EMAIL_DOMAIN_LIST
,DBANAME_LIST
,FIRMNAME_LIST
,WEBSITE_LIST

,CASE WHEN UPPER(AGENCY_NAME) LIKE '%ADRIANA\'S%' THEN 'ADRIANA\'S INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%ADRIANAS%' THEN 'ADRIANA\'S INSURANCE'
WHEN UPPER(AGENCY_NAME) = 'AIG' THEN 'AIG'
WHEN UPPER(AGENCY_NAME) LIKE  '%ALLIANT%' THEN 'ALLIANT'
WHEN UPPER(AGENCY_NAME) LIKE  '%AMERIPRISE%' THEN 'AMERIPRISE'
WHEN UPPER(AGENCY_NAME) LIKE  '%ARDONAGH%' THEN 'ARDONAGH'
WHEN UPPER(AGENCY_NAME) LIKE  '%ASPEN%' THEN 'ASPEN'
WHEN UPPER(AGENCY_NAME) LIKE  '%ASSURANT%' THEN 'ASSURANT'
WHEN UPPER(AGENCY_NAME) LIKE  '%ASSURED PARTNERS%' THEN 'ASSURED PARTNERS'
WHEN UPPER(AGENCY_NAME) LIKE  '%ASSUREDPARTNERS%' THEN 'ASSURED PARTNERS'
WHEN UPPER(AGENCY_NAME) LIKE  '%ASSURITY%' THEN 'ASSURITY'
WHEN UPPER(AGENCY_NAME) LIKE  '%AUTO CLUB%' THEN 'AUTO CLUB'
WHEN UPPER(AGENCY_NAME) LIKE  '%AUTO-OWNERS%' THEN 'AUTO-OWNERS INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%AXA EQUITABLE%' THEN 'AXA EQUITABLE'
WHEN UPPER(AGENCY_NAME) LIKE  '%BAMR%' THEN 'BAMR'
WHEN UPPER(AGENCY_NAME) LIKE  '%BANNER LIFE%' THEN 'BANNER LIFE'
WHEN UPPER(AGENCY_NAME) LIKE  '%BERKLEY%' THEN 'BERKLEY'
WHEN UPPER(AGENCY_NAME) LIKE  '%BESTOW%' THEN 'BESTOW'
WHEN UPPER(AGENCY_NAME) LIKE  '%BLUE CROSS%' THEN 'BLUE CROSS BLUE SHIELD'
WHEN UPPER(AGENCY_NAME) LIKE  '%BLUE SHIELD%' THEN 'BLUE CROSS BLUE SHIELD'
WHEN UPPER(AGENCY_NAME) LIKE  '%BMS%' THEN 'BMS'
WHEN UPPER(AGENCY_NAME) LIKE  '%BRIGHTHOUSE%' THEN 'BRIGHT HOUSE'
WHEN UPPER(AGENCY_NAME) LIKE  '%BRIGHTWAY%' THEN 'BRIGHTWAY'
WHEN UPPER(AGENCY_NAME) LIKE  '%BROWN & BROWN%' THEN 'BROWN & BROWN'
WHEN UPPER(AGENCY_NAME) LIKE  '%CAREFIRST%' THEN 'CAREFIRST'
WHEN UPPER(AGENCY_NAME) LIKE  '%CARESOURCE%' THEN 'CARESOURCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%CENTENE%' THEN 'CENTENE'
WHEN UPPER(AGENCY_NAME) LIKE  '%CHUBB INA%' THEN 'CHUBBINA'
WHEN UPPER(AGENCY_NAME) LIKE  '%CHURCH MUTUAL%' THEN 'CHURCH MUTUAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%CIGNA%' THEN 'CIGNA'
WHEN UPPER(AGENCY_NAME) LIKE  '%CINCINNATI%' THEN 'CINCINNATI'
WHEN UPPER(AGENCY_NAME) LIKE  '%CITIZENS%' THEN 'CITIZENS'
WHEN UPPER(AGENCY_NAME) LIKE  '%COLUMBUS LIFE%' THEN 'COLUMBUS LIFE'
WHEN UPPER(AGENCY_NAME) LIKE  '%CORE SPECIALTY%' THEN 'CORE SPECIALTY'
WHEN UPPER(AGENCY_NAME) LIKE  '%COREBRIDGE%' THEN 'COREBRIDGE'
WHEN UPPER(AGENCY_NAME) LIKE  '%COUNTRY FINANCIAL%' THEN 'COUNTRY FINANCIAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%CUMIS%' THEN 'CUMIS'
WHEN UPPER(AGENCY_NAME) LIKE  '%CVS%' THEN 'CVS'
WHEN UPPER(AGENCY_NAME) LIKE  '%DONEGAL%' THEN 'DONEGAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%ELEVANCE%' THEN 'ELEVANCE'
WHEN UPPER(AGENCY_NAME) = 'EMC' THEN 'EMC INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%ENCOVA%' THEN 'ENCOVA'
WHEN UPPER(AGENCY_NAME) LIKE  '%ERIE%' THEN 'ERIE'
WHEN UPPER(AGENCY_NAME) LIKE  '%ESTRELLA%' THEN 'ESTRELLA'
WHEN UPPER(AGENCY_NAME) LIKE  '%EVEREST%' THEN 'EVEREST'
WHEN UPPER(AGENCY_NAME) LIKE  '%FAIRFAX%' THEN 'FAIRFAX'
WHEN UPPER(AGENCY_NAME) LIKE  '%FANHUA%' THEN 'FANHUA'
WHEN UPPER(AGENCY_NAME) LIKE  '%FARM BUREAU%' THEN 'FARM BUREAU'
WHEN UPPER(AGENCY_NAME) LIKE  '%FARMERS%' THEN 'FARMERS INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%FCCI%' THEN 'FCCI'
WHEN UPPER(AGENCY_NAME) LIKE  '%FEDERATED%' THEN 'FEDERATED'
WHEN UPPER(AGENCY_NAME) LIKE  '%FIDELITY%' THEN 'FIDELITY'
WHEN UPPER(AGENCY_NAME) LIKE  '%FLORIDA%' THEN 'FLORIDA'
WHEN UPPER(AGENCY_NAME) LIKE  '%FM GLOBAL%' THEN 'FM GLOBAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%FORESTERS FINANCIAL%' THEN 'FORESTERS FINANCIAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%FORMERLY%' THEN 'FORMERLY'
WHEN UPPER(AGENCY_NAME) LIKE '%FRANKENMUTH%' THEN 'FRANKENMUTH'
WHEN UPPER(AGENCY_NAME) LIKE '%FREEWAY%' THEN 'FREEWAY INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%FRED L%' THEN 'FRED LOYA INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%GALLAGHER%' THEN 'GALLAGHER'
WHEN UPPER(AGENCY_NAME) LIKE  '%GEICO%' THEN 'GEICO'
WHEN UPPER(AGENCY_NAME) LIKE  '%GOOSEHEAD%' THEN 'GOOSEHEAD'
WHEN UPPER(AGENCY_NAME) LIKE  '%GRANGE%' THEN 'GRANGE'
WHEN UPPER(AGENCY_NAME) LIKE  '%GREAT AMER%' THEN 'GREAT AMER'
WHEN UPPER(AGENCY_NAME) LIKE  '%GREAT WESTERN%' THEN 'GREAT WESTERN'
WHEN UPPER(AGENCY_NAME) LIKE  '%GUARDIAN%' THEN 'GUARDIAN'
WHEN UPPER(AGENCY_NAME) LIKE  '%GUIDEWELL%' THEN 'GUIDEWELL'
WHEN UPPER(AGENCY_NAME) LIKE  '%HANOVER%' THEN 'HANOVER'
WHEN UPPER(AGENCY_NAME) LIKE  '%HARTFORD%' THEN 'HARTFORD'
WHEN UPPER(AGENCY_NAME) LIKE  '%HCSC%' THEN 'HCSC'
WHEN UPPER(AGENCY_NAME) LIKE  '%HEALTH NET%' THEN 'HEALTH NET'
WHEN UPPER(AGENCY_NAME) LIKE  '%HIGHMARK%' THEN 'HIGHMARK'
WHEN UPPER(AGENCY_NAME) LIKE  '%HOWDEN%' THEN 'HOWDEN'
WHEN UPPER(AGENCY_NAME) LIKE  '%HUB INTERNATIONAL%' THEN 'HUB INTERNATIONAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%HUMANA%' THEN 'HUMANA'
WHEN UPPER(AGENCY_NAME) LIKE  '%ICW%' THEN 'ICW'
WHEN UPPER(AGENCY_NAME) LIKE  '%INDEPENDENCE%' THEN 'INDEPENDENCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%INTACT US%' THEN 'INTACT US'
WHEN UPPER(AGENCY_NAME) LIKE  '%JOHN HANCOCK%' THEN 'JOHN HANCOCK'
WHEN UPPER(AGENCY_NAME) = 'LPL' THEN 'LPL Financial'
WHEN UPPER(AGENCY_NAME) LIKE '%LPL Fina' THEN 'LPL Financial'
WHEN UPPER(AGENCY_NAME) LIKE  '%KAISER%' THEN 'KAISER'
WHEN UPPER(AGENCY_NAME) LIKE  '%KEMPER%' THEN 'KEMPER'
WHEN UPPER(AGENCY_NAME) LIKE  '%KINSALE%' THEN 'KINSALE'
WHEN UPPER(AGENCY_NAME) LIKE  '%KY FARM%' THEN 'KY FARM'
WHEN UPPER(AGENCY_NAME) LIKE  '%LIBERTY MUTUAL%' THEN 'LIBERTY MUTUAL'
--WHEN UPPER(AGENCY_NAME) LIKE  '%LIBERTY%' THEN 'LIBERTY'
WHEN UPPER(AGENCY_NAME) LIKE  '%LINCOLN%' THEN 'LINCOLN'
WHEN UPPER(AGENCY_NAME) LIKE  '%LOCAL INITIATIVE HEALTH AUTHORITY%' THEN 'LOCAL INITIATIVE HEALTH AUTHORITY'
WHEN UPPER(AGENCY_NAME) LIKE  '%LOCKTON%' THEN 'LOCKTON'
WHEN UPPER(AGENCY_NAME) LIKE  '%MAPFRE%' THEN 'MAPFRE'
WHEN UPPER(AGENCY_NAME) LIKE  '%MARKEL%' THEN 'MARKEL'
WHEN UPPER(AGENCY_NAME) LIKE '%MARSH MC%' THEN 'MARSH & MCLENNAN'
WHEN UPPER(AGENCY_NAME) LIKE '%MARSH & MCLENNAN%' THEN 'MARSH & MCLENNAN'
WHEN UPPER(AGENCY_NAME) LIKE '%MARSH AND MC%' THEN 'MARSH & MCLENNAN'
WHEN UPPER(AGENCY_NAME) LIKE '%MARSH MCLENNAN%' THEN 'MARSH & MCLENNAN'
WHEN UPPER(AGENCY_NAME) LIKE  '%MASS MUTUAL%' THEN 'MASS MUTUAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%MCGRIFF IN%' THEN 'MCGRIFF INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%MERCURY%' THEN 'MERCURY'
WHEN UPPER(AGENCY_NAME) LIKE  '%MERCER%' THEN 'MERCER'
WHEN UPPER(AGENCY_NAME) LIKE  '%MERRILL%' THEN 'MERRILL LYNCHH'
WHEN UPPER(AGENCY_NAME) LIKE  '%METROPOLITAN%' THEN 'METROPOLITAN'
WHEN UPPER(AGENCY_NAME) LIKE  '%MICHIGAN FARM BUREAU%' THEN 'MICHIGAN FARM BUREAU'
WHEN UPPER(AGENCY_NAME) LIKE  '%MIDLAND NATIONAL%' THEN 'MIDLAND NATIONAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%MINNESOTA%' THEN 'MINNESOTA'
WHEN UPPER(AGENCY_NAME) LIKE  '%MOLINA%' THEN 'MOLINA'
WHEN UPPER(AGENCY_NAME) LIKE  '%MORGAN STAN%' THEN 'MORGAN STANLEY'
WHEN UPPER(AGENCY_NAME) LIKE  '%MORTGAGE GUAR%' THEN 'MORTGAGE GUAR'
WHEN UPPER(AGENCY_NAME) LIKE  '%MUNICH-AMER%' THEN 'MUNICH-AMER'
WHEN UPPER(AGENCY_NAME) LIKE  '%MUTUAL OF OMAHA%' THEN 'MUTUAL OF OMAHA'
WHEN UPPER(AGENCY_NAME) LIKE  '%NATIONWIDE%' THEN 'NATIONWIDE'
WHEN UPPER(AGENCY_NAME) LIKE  '%NEW YORK LIFE%' THEN 'NEW YORK LIFE'
WHEN UPPER(AGENCY_NAME) LIKE  '%NFP%' THEN 'NFP'
WHEN UPPER(AGENCY_NAME) LIKE  '%NJM%' THEN 'NJM'
WHEN UPPER(AGENCY_NAME) LIKE  '%NORTH AMERICAN%' THEN 'NORTH AMERICAN'
WHEN UPPER(AGENCY_NAME) LIKE  '%NORTH CAROLINA FARM BUREAU%' THEN 'NORTH CAROLINA FARMBUREAU'
WHEN UPPER(AGENCY_NAME) LIKE  '%NORTHWESTERN MUTUAL%' THEN 'NORTHWESTERN MUTUAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%OLD REPUBLIC%' THEN 'OLD REPUBLIC'
WHEN UPPER(AGENCY_NAME) LIKE  '%PACIFIC LIFE%' THEN 'PACIFIC LIFE'
WHEN UPPER(AGENCY_NAME) LIKE  '%PALISADES%' THEN 'PALISADES'
WHEN UPPER(AGENCY_NAME) LIKE  '%PARTNERRE%' THEN 'PARTNERRE'
WHEN UPPER(AGENCY_NAME) LIKE  '%PAUL DAVIS RESTORATION%' THEN 'PAUL DAVIS RESTORATION'
WHEN UPPER(AGENCY_NAME) LIKE  '%PENN MUTUAL%' THEN 'PENN MUTUAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%PETERSON INTERNATIONAL%' THEN 'PETERSON INTERNATIONAL'
--WHEN UPPER(AGENCY_NAME) LIKE  '%PHYSICIAN%' THEN 'PHYSICIAN'
WHEN UPPER(AGENCY_NAME) LIKE  '%POINT32HEALTH%' THEN 'POINT32HEALTH'
WHEN UPPER(AGENCY_NAME) LIKE  '%PRINCIPAL%' THEN 'PRINCIPAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%PROASSURANCE%'  THEN 'PROASSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%PROGRESSIVE%' THEN 'PROGRESSIVE'
WHEN UPPER(AGENCY_NAME) LIKE  '%PRONTO%' THEN 'PRONTO'
WHEN UPPER(AGENCY_NAME) LIKE  '%PROSPERITY LIFE%' THEN 'PROSPERITY LIFE'
WHEN UPPER(AGENCY_NAME) LIKE  '%PROTECTIVE LIFE%' THEN 'PROTECTIVE LIFE'
WHEN UPPER(AGENCY_NAME) LIKE  '%PRUDENTIAL%' THEN 'PRUDENTIAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%QBE%' THEN 'QBE'
WHEN UPPER(AGENCY_NAME) LIKE  '%RAYMOND JAMES%' THEN 'RAYMOND JAMES'
WHEN UPPER(AGENCY_NAME) LIKE  '%RENAISSANCERE%' THEN 'RENAISSANCERE'
WHEN UPPER(AGENCY_NAME) LIKE  '%RLI GROUP%' THEN 'RLI GROUP'
WHEN UPPER(AGENCY_NAME) LIKE '%ROLLO INSURANCE%' THEN 'ROLLO INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  '%SAFETY%' THEN 'SAFETY'
WHEN UPPER(AGENCY_NAME) LIKE  '%SAGICOR%' THEN 'SAGICOR'
WHEN UPPER(AGENCY_NAME) LIKE  '%SAVINGS BANK%' THEN 'SAVINGS BANK'
WHEN UPPER(AGENCY_NAME) LIKE  '%SCOR%' THEN 'SCOR'
WHEN UPPER(AGENCY_NAME) LIKE  '%SEBANDA%' THEN 'SEBANDA'
WHEN UPPER(AGENCY_NAME) LIKE  '%SECURA%' THEN 'SECURA'
WHEN UPPER(AGENCY_NAME) LIKE  '%SELECTIVE%' THEN 'SELECTIVE'
WHEN UPPER(AGENCY_NAME) LIKE  '%SENTRY%' THEN 'SENTRY'
WHEN UPPER(AGENCY_NAME) LIKE  '%SHELTER%' THEN 'SHELTER'
WHEN UPPER(AGENCY_NAME) LIKE  '%SIRIUSPOINT%' THEN 'SIRIUSPOINT'
WHEN UPPER(AGENCY_NAME) LIKE  '%SKYWARD SPECIALTY%' THEN 'SKYWARD SPECIALTY'
WHEN UPPER(AGENCY_NAME) LIKE  '%SOMPO%' THEN 'SOMPO'
WHEN UPPER(AGENCY_NAME) LIKE  '%SOUTHERN FARM BUREAU%' THEN 'SOUTHERN FARM BUREAU'
WHEN UPPER(AGENCY_NAME) LIKE  '%STARR%' THEN 'STARR'
WHEN UPPER(AGENCY_NAME) LIKE  '%STATE COMPENSATION%' THEN 'STATE COMPENSATION'
WHEN UPPER(AGENCY_NAME) LIKE  '%STATE FARM%' THEN 'STATE FARM'
WHEN UPPER(AGENCY_NAME) LIKE  '%STATE INS FUND%' THEN 'STATE INS FUND'
WHEN UPPER(AGENCY_NAME) LIKE  '%STEADFAST%' THEN 'STEADFAST'
WHEN UPPER(AGENCY_NAME) LIKE  '%SWISS REINS%' THEN 'SWISS REINS'
WHEN UPPER(AGENCY_NAME) LIKE  '%SYMETRA%' THEN 'SYMETRA'
WHEN UPPER(AGENCY_NAME) LIKE  '%TEXAS FARM BUREAU%' THEN 'TEXAS FARM BUREAU'
WHEN UPPER(AGENCY_NAME) LIKE  '%TN FARMERS%' THEN 'TN FARMERS'
WHEN UPPER(AGENCY_NAME) LIKE  '%TOKIO MARINE%' THEN 'TOKIO MARINE'
WHEN UPPER(AGENCY_NAME) LIKE  '%TRANSAMERICA%' THEN 'TRANSAMERICA'
WHEN UPPER(AGENCY_NAME) LIKE  '%TRAVELERS%' THEN 'TRAVELERS'
WHEN UPPER(AGENCY_NAME) LIKE  'TRUIST%' THEN 'TRUIST'
WHEN UPPER(AGENCY_NAME) LIKE  '%TRUPANION%' THEN 'TRUPANION'
WHEN UPPER(AGENCY_NAME) LIKE  '%TX MUTUAL%' THEN 'TX MUTUAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%UNITED FIRE%' THEN 'UNITED FIRE'
WHEN UPPER(AGENCY_NAME) LIKE  '%UNITEDHEALTH%' THEN 'UNITEDHEALTH'
WHEN UPPER(AGENCY_NAME) LIKE  '%UNITEDHEALTHCARE%' THEN 'UNITEDHEALTHCARE'
WHEN UPPER(AGENCY_NAME) LIKE  '%UNIVERSAL%' THEN 'UNIVERSAL'
WHEN UPPER(AGENCY_NAME) LIKE  '%UPMC%' THEN 'UPMC'
WHEN UPPER(AGENCY_NAME) LIKE  '%USAA%' THEN 'USAA'
WHEN UPPER(AGENCY_NAME) LIKE  '%UTICA%' THEN 'UTICA'
WHEN UPPER(AGENCY_NAME) LIKE  '%WE INSURE GROUP%' THEN 'WE INSURE GROUP'
WHEN UPPER(AGENCY_NAME) LIKE  '%WELLS FARGO%' THEN 'WELLS FARGO'
WHEN UPPER(AGENCY_NAME) LIKE  '%WEST BEND%' THEN 'WEST BEND'
WHEN UPPER(AGENCY_NAME) LIKE  '%WESTERN NATL%' THEN 'WESTERN NATL'
WHEN UPPER(AGENCY_NAME) LIKE  '%WESTFIELD%' THEN 'WESTFIELD'
WHEN UPPER(AGENCY_NAME) LIKE  '%WTW%' THEN 'WTW'
WHEN UPPER(AGENCY_NAME) LIKE  '%XL AMERICA%' THEN 'XL AMERICA'
WHEN UPPER(AGENCY_NAME) LIKE  '%ZURICH%' THEN 'ZURICH'
WHEN UPPER(AGENCY_NAME) LIKE  'AUB %' THEN 'AUB'
WHEN UPPER(AGENCY_NAME) LIKE  'AXIS IN%' THEN 'AXIS INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE  'CSAA%' THEN 'CSAA'
WHEN UPPER(AGENCY_NAME) LIKE  'USI %' THEN 'USI'
WHEN UPPER(AGENCY_NAME) LIKE '%A-1 INSURANCE%' OR UPPER(AGENCY_NAME) LIKE '%A1 INSURANCE%'  THEN 'A1 INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%AAA%' THEN 'AAA'
WHEN UPPER(AGENCY_NAME) LIKE '%ABSTRACT & TITLE%' OR UPPER(AGENCY_NAME) LIKE '%ABSTRACTS & LAND TITLES%'  THEN 'ABSTRACTS & LAND TITLES'
WHEN UPPER(AGENCY_NAME) LIKE '%ACCESS TITLE%' THEN 'ACCESS TITLE'
WHEN UPPER(AGENCY_NAME) LIKE '%ACCURATE%' THEN 'ACCURATE TITLE'
WHEN UPPER(AGENCY_NAME) LIKE '%ACE INS%' THEN 'ACE INSURANCE GROUP'
WHEN UPPER(AGENCY_NAME) LIKE '%ACRISURE%' THEN 'ACRISURE'
WHEN UPPER(AGENCY_NAME) LIKE '%ACUITY%' THEN 'ACUITY INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%AETNA%' THEN 'AETNA'
WHEN UPPER(AGENCY_NAME) LIKE '%AF GROUP%' THEN 'AF GROUP'
WHEN UPPER(AGENCY_NAME) LIKE '%AFLAC%' THEN 'AFLAC INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%ALLIANZ%' THEN 'ALLIANZ'
WHEN UPPER(AGENCY_NAME) LIKE '%ALLSTATE%' THEN 'ALLSTATE'
WHEN UPPER(AGENCY_NAME) LIKE '%AMER INTL%' THEN 'AMER INTL'
WHEN UPPER(AGENCY_NAME) LIKE '%AMERICAN ADVANTAGE%' THEN 'AMERICAN ADVANTAGE'
WHEN UPPER(AGENCY_NAME) LIKE '%AMERICAN AMICABLE%' THEN 'AMERICAN AMICABLE'
WHEN UPPER(AGENCY_NAME) LIKE '%AMERICAN CONTINENTAL%' THEN 'AMERICAN CONTINENTAL'
WHEN UPPER(AGENCY_NAME) LIKE '%AMERICAN FAMILY%' THEN 'AMERICAN FAMILY INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%AMERICAN REPUBLIC INSURANCE%' THEN 'AMERICAN REPUBLIC INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%AMICA %' THEN 'AMICA'
WHEN UPPER(AGENCY_NAME) LIKE '%AMTRUST%' THEN 'AMTRUST'
WHEN UPPER(AGENCY_NAME) LIKE '%AMWINS%' THEN 'AMWINS'
WHEN UPPER(AGENCY_NAME) LIKE '%AON PLC%' THEN 'AON PLC'
WHEN UPPER(AGENCY_NAME) LIKE '%ARBELLA%' THEN 'ARBELLA'
WHEN UPPER(AGENCY_NAME) LIKE '%BROWN & BROWN%' THEN 'BROWN & BROWN'
WHEN UPPER(AGENCY_NAME) LIKE '%COMMUNITY FIRST%' THEN 'COMMUNITY FIRST'
--WHEN UPPER(AGENCY_NAME) LIKE '%COMMUNITY INSURANCE%' THEN 'COMMUNITY INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%COMMUNITY TITLE%' THEN 'COMMUNITY TITLE'
WHEN UPPER(AGENCY_NAME) LIKE '%COUNTRY FINANCIAL%' THEN 'COUNTRY FINANCIAL' 
WHEN UPPER(AGENCY_NAME) LIKE '%FARMERS%' THEN 'FARMERS' 
WHEN UPPER(AGENCY_NAME) LIKE '%FIRST AMERICAN%' THEN 'FIRST AMERICAN TITLE INSURANCE COMPANY'
WHEN UPPER(AGENCY_NAME) LIKE '%FIRST CHOICE%' OR UPPER(AGENCY_NAME) LIKE '%FCIS%' THEN 'FIRST CHOICE INSURANCE SOLUTIONS'
--WHEN UPPER(AGENCY_NAME) LIKE '%FIRST INSURANCE%' THEN 'FIRST INSURANCE GROUP'
WHEN UPPER(AGENCY_NAME) LIKE '%GOOSEHEAD%' THEN 'GOOSEHEAD INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%GOWEY%' THEN 'GOWEY ABSTRACT & TITLE COMPANY'
WHEN UPPER(AGENCY_NAME) LIKE '%GREAT INSURANCE%' THEN 'GREAT INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%GREAT LAKES%' THEN 'GREAT LAKES INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%MIDWEST%' THEN 'MIDWEST'
WHEN UPPER(AGENCY_NAME) LIKE '%NEW CASTLE%' THEN 'NEW CASTLE TITLE'
WHEN UPPER(AGENCY_NAME) LIKE '%NEW YORK LIFE%' THEN 'NEW YORK LIFE'
WHEN UPPER(AGENCY_NAME) LIKE '%NORTHWESTERN MUTUAL%' THEN 'NORTHWESTERN MUTUAL'
--WHEN UPPER(AGENCY_NAME) LIKE '%PREMIER INS%' THEN 'PREMIER'
WHEN UPPER(AGENCY_NAME) LIKE '%PRIME INSURANCE%' THEN 'PRIME INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%PRIMERICA%' THEN 'PRIMERICA FINANCIAL SERVICES' 
WHEN UPPER(AGENCY_NAME) LIKE '%PRUDENTIAL%' THEN 'PRUDENTIAL'
WHEN UPPER(AGENCY_NAME) LIKE '%REAL INSURANCE%' THEN 'REAL INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%RICHARDS%' THEN 'RICHARDS INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%RURAL MUTUAL%' THEN 'RURAL MUTUAL INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%RUSS DARROW%' THEN 'RUSS DARROW'
WHEN UPPER(AGENCY_NAME) LIKE '%SECURITY FIRST%' THEN 'SECURITY FIRST INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%SMART INSURANCE%' THEN 'SMART INSURANCE'
WHEN UPPER(AGENCY_NAME) LIKE '%SPECTRUM INSURANCE%' THEN 'SPECTRUM INSURANCE GROUP'
WHEN UPPER(AGENCY_NAME) LIKE '%STATE FARM%' THEN 'STATE FARM'
WHEN UPPER(AGENCY_NAME) LIKE '%THRIVENT%' THEN 'THRIVENT'
WHEN UPPER(AGENCY_NAME) LIKE 'ALFA %' THEN 'ALFA'
ELSE UPPER(COALESCE(AGENCY_NAME, 'Agent - ' || FULLNAME)) END AS AGENCY_GROUP
--select top 100 *
FROM DATA_LAKE.BIA_ANALYTICS.agency_list_carrier
--WHERE upper(agency_name) LIKE '%MARSH%'
;

select top 10 * from
RETAIL_PROD.SCH_EDW.DS_PCCE_TERMINATION_CALL_DETAIL

--********Qry 13 *********
--##### Final Tableau dashboard
CREATE or replace TABLE agency_group_list as
select
PLACE_ID, FULL_ADDRESS, FORMATTED_ADDRESS, ADDRESS, ADDRESS_SECOND_LINE, CITY, STATE, ZIP, AGENCY_NAME, AGENCY_GROUP, 
GEOLOCATION_URL, LATITUDE,	LONGITUDE, PRIMARY_PHONE, FULLNAME, OFFICE_COUNT,
--MAX_BY(BUSINESS_TYPE, CASE WHEN business_type like '%insurance%' THEN 1 ELSE 0 END) OVER(PARTITION BY AGENCY_GROUP, STATE) BUSINESS_TYPE, EMAIL_BUSINESSTYPE
--MIN_BY(WEBSITE, LENGTH(WEBSITE)) OVER(PARTITION BY AGENCY_GROUP, STATE) WEBSITE,
MAX(RATING) OVER(PARTITION BY AGENCY_GROUP, STATE) RATING, 
--MAX(IS_OPEN_ON_WEEKENDS) OVER(PARTITION BY AGENCY_GROUP, STATE) IS_OPEN_ON_WEEKENDS, 
SUM(OFFICE_COUNT) OVER(PARTITION BY AGENCY_GROUP, STATE) number_office,
CASE WHEN UPPER(AGENCY_GROUP) LIKE 'AGENT - %' THEN 'Agent'

WHEN UPPER(AGENCY_GROUP) LIKE '%FRED LOYA INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%FREEWAY INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%A-MAX AUTO INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%LA FAMILIA AUTO INSURANCE & TAX SERVICES%'
OR UPPER(AGENCY_GROUP) LIKE '%AI UNITED INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%L.A. INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%CM SR22 INSURANCE GROUP%'
OR UPPER(AGENCY_GROUP) LIKE '%COST-U-LESS INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%AMTEX INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%AMTEX AUTO INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%AUTO INTERNATIONAL INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%ADRIANA%'
OR UPPER(AGENCY_GROUP) LIKE '%AALL INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%SMART INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%TIA- TEXAS INSURANCE AGENCY%'
OR UPPER(AGENCY_GROUP) = 'ACCEPTANCE INSURANCE'
THEN 'Non Standard'

WHEN UPPER(AGENCY_GROUP) LIKE 'AUB %'
OR UPPER(AGENCY_GROUP) LIKE '%BMS %'
OR UPPER(AGENCY_GROUP) LIKE '%TIH %'
OR UPPER(AGENCY_GROUP) LIKE '%WTW %'
OR UPPER(AGENCY_GROUP) LIKE '%ACRISURE%'
OR UPPER(AGENCY_GROUP) LIKE '%ALLIANT%'
OR UPPER(AGENCY_GROUP) LIKE '%AMWINS%'
OR UPPER(AGENCY_GROUP) LIKE '%AON PLC%'
OR UPPER(AGENCY_GROUP) = 'AON'
OR UPPER(AGENCY_GROUP) LIKE '%ARDONAGH%'
OR UPPER(AGENCY_GROUP) LIKE '%ASSUREDPARTNERS%'
OR UPPER(AGENCY_GROUP) LIKE '%ASSURED PARTNERS%'
OR UPPER(AGENCY_GROUP) LIKE '%BROWN & BROWN%'
OR UPPER(AGENCY_GROUP) LIKE '%FANHUA%'
OR UPPER(AGENCY_GROUP) LIKE '%GALLAGHER%'
OR UPPER(AGENCY_GROUP) LIKE '%HOWDEN%'
OR UPPER(AGENCY_GROUP) LIKE '%HUB INTERNATIONAL%'
OR UPPER(AGENCY_GROUP) LIKE '%INSZONE INSURANCE SERVICES%'
OR UPPER(AGENCY_GROUP) LIKE '%LOCKTON%'
OR UPPER(AGENCY_GROUP) = 'MARSH'
OR UPPER(AGENCY_GROUP) LIKE '%MARSH MC%'
OR UPPER(AGENCY_GROUP) LIKE '%MARSH & MC%'
OR UPPER(AGENCY_GROUP) LIKE '%MARSH AND MC%'
OR UPPER(AGENCY_GROUP) LIKE '%MARSH MCLENNAN%'
OR UPPER(AGENCY_GROUP) LIKE '%MCGRIFF INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%MERCER%'
OR UPPER(AGENCY_GROUP) LIKE '%NFP%'
--OR UPPER(AGENCY_GROUP) LIKE 'PREMIER INS%'
OR UPPER(AGENCY_GROUP) LIKE '%ROLLO INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%STEADFAST%'
OR UPPER(AGENCY_GROUP) LIKE 'TRUIST %'
OR UPPER(AGENCY_GROUP) = 'TRUIST'
OR UPPER(AGENCY_GROUP) LIKE '%USI %'
OR UPPER(AGENCY_GROUP) = 'USI'
THEN 'Broker'

WHEN UPPER(AGENCY_GROUP) LIKE '%ESTRELLA%'
OR UPPER(AGENCY_GROUP) LIKE '%SEBANDA%'
OR UPPER(AGENCY_GROUP) LIKE '%PRONTO%'
OR UPPER(AGENCY_GROUP) LIKE '%BRIGHTWAY%'
OR UPPER(AGENCY_GROUP) LIKE '%GOOSEHEAD%'
OR UPPER(AGENCY_GROUP) LIKE '%PAUL DAVIS RESTORATION%'
OR UPPER(AGENCY_GROUP) LIKE '%WE INSURE GROUP%'
THEN 'Franchise'

WHEN UPPER(AGENCY_GROUP) LIKE '%AFLAC%'
OR UPPER(AGENCY_GROUP) LIKE '%ALLIANZ%'
OR UPPER(AGENCY_GROUP) LIKE '%AMERICAN AMICABLE%'
OR UPPER(AGENCY_GROUP) LIKE '%AMERICAN CONTINENTAL%'
OR UPPER(AGENCY_GROUP) LIKE '%ASSURITY%'
OR UPPER(AGENCY_GROUP) LIKE '%AXA EQUITABLE%'
OR UPPER(AGENCY_GROUP) LIKE '%BESTOW%'
OR UPPER(AGENCY_GROUP) LIKE '%BRIGHTHOUSE%'
OR UPPER(AGENCY_GROUP) LIKE '%CINCINNATI%'
OR UPPER(AGENCY_GROUP) LIKE '%COREBRIDGE%'
OR UPPER(AGENCY_GROUP) LIKE '%ENCOVA%'
OR UPPER(AGENCY_GROUP) LIKE '%FIRST COMMAND%'
OR UPPER(AGENCY_GROUP) LIKE '%GREAT WESTERN%'
OR UPPER(AGENCY_GROUP) LIKE '%GUARDIAN%'
OR UPPER(AGENCY_GROUP) LIKE '%JOHN HANCOCK%'
OR UPPER(AGENCY_GROUP) LIKE '%LIFE%'
OR UPPER(AGENCY_GROUP) LIKE '%LINCOLN%'
OR UPPER(AGENCY_GROUP) LIKE '%MIDLAND NATIONAL%'
OR UPPER(AGENCY_GROUP) LIKE '%MINNESOTA%'
OR UPPER(AGENCY_GROUP) LIKE '%NATIONWIDE%'
OR UPPER(AGENCY_GROUP) LIKE '%NORTH AMERICAN%'
OR UPPER(AGENCY_GROUP) LIKE '%PETERSON INTERNATIONAL%'
OR UPPER(AGENCY_GROUP) LIKE '%PRINCIPAL%'
OR UPPER(AGENCY_GROUP) LIKE '%PRUDENTIAL%'
OR UPPER(AGENCY_GROUP) LIKE '%SAGICOR%'
OR UPPER(AGENCY_GROUP) LIKE '%SYMETRA%'
OR UPPER(AGENCY_GROUP) LIKE '%TRANSAMERICA%'
OR UPPER(AGENCY_GROUP) LIKE '%VALIC%'
OR UPPER(AGENCY_GROUP) LIKE '%WOODMEN%'
OR UPPER(AGENCY_GROUP) LIKE '%ZURICH%'
THEN 'Life'

WHEN UPPER(AGENCY_GROUP) LIKE '%AETNA%'
OR UPPER(AGENCY_GROUP) LIKE '%ANTHEM%'
OR UPPER(AGENCY_GROUP) LIKE '%BLUE CROSS%'
OR UPPER(AGENCY_GROUP) LIKE '%BLUE SHIELD%'
OR UPPER(AGENCY_GROUP) LIKE '%CAREFIRST%'
OR UPPER(AGENCY_GROUP) LIKE '%CARESOURCE%'
OR UPPER(AGENCY_GROUP) LIKE '%CENTENE%'
OR UPPER(AGENCY_GROUP) LIKE '%CIGNA%'
OR UPPER(AGENCY_GROUP) LIKE '%CUSTARD%'
OR UPPER(AGENCY_GROUP) LIKE '%CVS%'
OR UPPER(AGENCY_GROUP) LIKE '%DENTAL%'
OR UPPER(AGENCY_GROUP) LIKE '%DIGNITY%'
OR UPPER(AGENCY_GROUP) LIKE '%ELEVANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%EYE%'
OR UPPER(AGENCY_GROUP) LIKE '%FLORIDA%'
OR UPPER(AGENCY_GROUP) LIKE '%FORMERLY%'
OR UPPER(AGENCY_GROUP) LIKE '%GUIDEWELL%'
OR UPPER(AGENCY_GROUP) LIKE '%HCSC%'
OR UPPER(AGENCY_GROUP) LIKE '%HEALTH%'
OR UPPER(AGENCY_GROUP) LIKE '%HIGHMARK%'
OR UPPER(AGENCY_GROUP) LIKE '%HMO%'
OR UPPER(AGENCY_GROUP) LIKE '%HUMANA%'
OR UPPER(AGENCY_GROUP) LIKE '%INDEPENDENCE%'
OR UPPER(AGENCY_GROUP) LIKE '%KAISER%'
OR UPPER(AGENCY_GROUP) LIKE '%METROPOLITAN%'
OR UPPER(AGENCY_GROUP) LIKE '%MOLINA%'
OR UPPER(AGENCY_GROUP) LIKE '%PHYSICIAN%'
OR UPPER(AGENCY_GROUP) LIKE '%SEDGWICK%'
OR UPPER(AGENCY_GROUP) LIKE '%UPMC%'
THEN 'Health'

WHEN UPPER(AGENCY_GROUP) = 'AIG'
OR UPPER(AGENCY_GROUP) LIKE '%ALLIANCEBERNSTEIN%'
OR UPPER(AGENCY_GROUP) LIKE '%AMERIPRISE%'
OR UPPER(AGENCY_GROUP) LIKE '%APOLLOGLOBAL%'
OR UPPER(AGENCY_GROUP) LIKE '%ASSET%'
OR UPPER(AGENCY_GROUP) LIKE '%BANK%'
OR UPPER(AGENCY_GROUP) LIKE '%BB&T%'
OR UPPER(AGENCY_GROUP) LIKE '%BLACKROCK%'
OR UPPER(AGENCY_GROUP) LIKE '%BLACKSTONE%'
OR UPPER(AGENCY_GROUP) LIKE '%CAPITAL%'
OR UPPER(AGENCY_GROUP) LIKE '%CARLYLE%'
OR UPPER(AGENCY_GROUP) LIKE '%CETERA%'
OR UPPER(AGENCY_GROUP) LIKE '%CHASE%'
OR UPPER(AGENCY_GROUP) LIKE '%CITI%'
OR UPPER(AGENCY_GROUP) LIKE '%COMERICA%'
OR UPPER(AGENCY_GROUP) LIKE '%CREDIT UNION%'
OR UPPER(AGENCY_GROUP) LIKE '%DODGE&COX%'
OR UPPER(AGENCY_GROUP) LIKE '%EATONVANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%EDWARD JONES%'
OR UPPER(AGENCY_GROUP) LIKE '%EQUITABLE%'
OR UPPER(AGENCY_GROUP) LIKE '%FIDELI%'
OR UPPER(AGENCY_GROUP) LIKE '%FINANC%'
OR UPPER(AGENCY_GROUP) LIKE '%FMR%'
OR UPPER(AGENCY_GROUP) LIKE '%FRANKLINTEMPLETON%'
OR UPPER(AGENCY_GROUP) LIKE '%FUND%'
OR UPPER(AGENCY_GROUP) LIKE '%GOLDMANSACHS%'
OR UPPER(AGENCY_GROUP) LIKE '%INVES%'
OR UPPER(AGENCY_GROUP) LIKE '%JP MORGAN%'
OR UPPER(AGENCY_GROUP) LIKE '%LEGGMASON%'
OR UPPER(AGENCY_GROUP) = 'LPL'
OR UPPER(AGENCY_GROUP) LIKE '%MERRILL%'
OR UPPER(AGENCY_GROUP) LIKE '%MORGAN STAN%'
OR UPPER(AGENCY_GROUP) LIKE '%MORGANSTAN%'
OR UPPER(AGENCY_GROUP) LIKE '%MUTUAL%'
OR UPPER(AGENCY_GROUP) LIKE '%NEUBERGERBERMAN%'
OR UPPER(AGENCY_GROUP) LIKE '%NORTHERNTRUST%'
OR UPPER(AGENCY_GROUP) LIKE '%NUVEEN%'
OR UPPER(AGENCY_GROUP) LIKE '%PIMCO%'
OR UPPER(AGENCY_GROUP) LIKE '%RAYMOND JAME%'
OR UPPER(AGENCY_GROUP) LIKE '%REAL ESTATE%'
OR UPPER(AGENCY_GROUP) LIKE '%REGIONS%'
OR UPPER(AGENCY_GROUP) LIKE '%ROBERT W. BAIRD & CO.%'
OR UPPER(AGENCY_GROUP) LIKE '%SCHWAB%'
OR UPPER(AGENCY_GROUP) LIKE '%STATESTREETGLOBAL%'
OR UPPER(AGENCY_GROUP) LIKE '%STIFEL%'
OR UPPER(AGENCY_GROUP) LIKE '%THRIVENT%'
OR UPPER(AGENCY_GROUP) LIKE '%TITLE%'
OR UPPER(AGENCY_GROUP) LIKE '%UBS%'
OR UPPER(AGENCY_GROUP) LIKE '%USBANCORP%'
OR UPPER(AGENCY_GROUP) LIKE '%VANGUARD%'
OR UPPER(AGENCY_GROUP) LIKE '%WADDELL & REED%'
OR UPPER(AGENCY_GROUP) LIKE '%WEALTH%'
OR UPPER(AGENCY_GROUP) LIKE '%WELLINGTON%'
OR UPPER(AGENCY_GROUP) LIKE '%WELLS FAR%'
OR UPPER(AGENCY_GROUP) LIKE '%WELLSFAR%'
THEN 'Financial Services'

WHEN 
-- OR UPPER(AGENCY_GROUP) LIKE '%ARCH%'
-- OR UPPER(AGENCY_GROUP) LIKE '%QBE%'
 UPPER(AGENCY_GROUP) LIKE '%AAA%'
OR UPPER(AGENCY_GROUP) LIKE '%ACE INSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%ACUITY,%'
OR UPPER(AGENCY_GROUP) LIKE '%AF GROUP%'
OR UPPER(AGENCY_GROUP) LIKE '%ALLIANZ%'
OR UPPER(AGENCY_GROUP) LIKE '%ALLSTATE%'
OR UPPER(AGENCY_GROUP) LIKE '%AMER INTL%'
OR UPPER(AGENCY_GROUP) LIKE '%AMERICAN FAMILY%'
OR UPPER(AGENCY_GROUP) LIKE '%AMERICAN NATIONAL%'
OR UPPER(AGENCY_GROUP) LIKE '%AMICA%'
OR UPPER(AGENCY_GROUP) LIKE '%AMTRUST%'
OR UPPER(AGENCY_GROUP) LIKE '%ARBELLA%'
OR UPPER(AGENCY_GROUP) LIKE '%ASPEN%'
OR UPPER(AGENCY_GROUP) LIKE '%ASSURANT%'
OR UPPER(AGENCY_GROUP) LIKE '%AUTO CLUB%'
OR UPPER(AGENCY_GROUP) LIKE '%AUTO-OWNERS%'
OR UPPER(AGENCY_GROUP) LIKE '%AXIS%'
OR UPPER(AGENCY_GROUP) LIKE '%BAMR%'
OR UPPER(AGENCY_GROUP) LIKE '%BERKLEY%'
OR UPPER(AGENCY_GROUP) LIKE '%CHUBB%'
OR UPPER(AGENCY_GROUP) LIKE '%CHURCH MUTUAL%'
OR UPPER(AGENCY_GROUP) LIKE '%CINNATI%'
OR UPPER(AGENCY_GROUP) LIKE '%CITIZENS%'
OR UPPER(AGENCY_GROUP) LIKE '%CNA%'
OR UPPER(AGENCY_GROUP) LIKE '%CORE SPECIALTY%'
OR UPPER(AGENCY_GROUP) LIKE '%COUNTRY FINANCIAL%'
OR UPPER(AGENCY_GROUP) LIKE '%CSAA%'
OR UPPER(AGENCY_GROUP) LIKE '%CUMIS%'
--OR UPPER(AGENCY_GROUP) = 'DIRECT AUTO INSURANCE'
OR UPPER(AGENCY_GROUP) LIKE '%DOCTORS%'
OR UPPER(AGENCY_GROUP) LIKE '%DONEGAL%'
OR UPPER(AGENCY_GROUP) = 'EMC INSURANCE'
OR UPPER(AGENCY_GROUP) LIKE '%ENCOVA%'
OR UPPER(AGENCY_GROUP) LIKE '%ERIE%'
OR UPPER(AGENCY_GROUP) LIKE '%EVEREST%'
OR UPPER(AGENCY_GROUP) LIKE '%FAIRFAX%'
OR UPPER(AGENCY_GROUP) LIKE '%FARM BUREAU%'
OR UPPER(AGENCY_GROUP) LIKE '%FARMERS%'
--OR UPPER(AGENCY_GROUP) LIKE '%FCCI%'
OR UPPER(AGENCY_GROUP) LIKE '%FEDERATED%'
OR UPPER(AGENCY_GROUP) LIKE '%FM GLOBAL%'
OR UPPER(AGENCY_GROUP) LIKE '%FRANKENMUTH%'
OR UPPER(AGENCY_GROUP) LIKE '%GEICO%'
OR UPPER(AGENCY_GROUP) LIKE '%GRANGE%'
OR UPPER(AGENCY_GROUP) LIKE '%GREAT AMER%'
OR UPPER(AGENCY_GROUP) LIKE '%HANOVER%'
OR UPPER(AGENCY_GROUP) LIKE '%HARTFORD%'
OR UPPER(AGENCY_GROUP) LIKE '%HORACE%'
--OR UPPER(AGENCY_GROUP) LIKE '%IAT%'
--OR UPPER(AGENCY_GROUP) LIKE '%ICW%'
OR UPPER(AGENCY_GROUP) LIKE '%INTACT US%'
OR UPPER(AGENCY_GROUP) LIKE '%KEMPER%'
OR UPPER(AGENCY_GROUP) LIKE '%KINSALE%'
OR UPPER(AGENCY_GROUP) LIKE '%KY FARM%'
OR UPPER(AGENCY_GROUP) LIKE '%LIBERTY MUTUAL%'
OR UPPER(AGENCY_GROUP) LIKE '%MAPFRE%'
OR UPPER(AGENCY_GROUP) LIKE '%MARKEL%'
OR UPPER(AGENCY_GROUP) LIKE '%MERCURY%'
OR UPPER(AGENCY_GROUP) LIKE '%MICHIGAN FARM BUREAU%'
OR UPPER(AGENCY_GROUP) LIKE '%MORTGAGE GUAR%'
OR UPPER(AGENCY_GROUP) LIKE '%MUNICH-AMER%'
OR UPPER(AGENCY_GROUP) LIKE '%NATIONWIDE%'
--OR UPPER(AGENCY_GROUP) LIKE '%NJM%'
OR UPPER(AGENCY_GROUP) LIKE '%NORTH CAROLINA FARM BUREAU%'
OR UPPER(AGENCY_GROUP) LIKE '%OLD REPUBLIC%'
OR UPPER(AGENCY_GROUP) LIKE '%PALISADES%'
OR UPPER(AGENCY_GROUP) LIKE '%PARTNERRE%'
OR UPPER(AGENCY_GROUP) LIKE '%PROASSURANCE%'
OR UPPER(AGENCY_GROUP) LIKE '%PROGRESSIVE%'
OR UPPER(AGENCY_GROUP) LIKE '%RENAISSANCERE%'
OR UPPER(AGENCY_GROUP) LIKE '%RLI GROUP%'
OR UPPER(AGENCY_GROUP) LIKE '%SAFETY%'
--OR UPPER(AGENCY_GROUP) LIKE '%SCOR%'
OR UPPER(AGENCY_GROUP) LIKE '%SECURA%'
OR UPPER(AGENCY_GROUP) LIKE '%SELECTIVE%'
OR UPPER(AGENCY_GROUP) LIKE '%SENTRY%'
OR UPPER(AGENCY_GROUP) LIKE '%SHELTER%'
OR UPPER(AGENCY_GROUP) LIKE '%SIRIUSPOINT%'
OR UPPER(AGENCY_GROUP) LIKE '%SKYWARD SPECIALTY%'
OR UPPER(AGENCY_GROUP) LIKE '%SOMPO%'
OR UPPER(AGENCY_GROUP) LIKE '%SOUTHERN FARM BUREAU%'
OR UPPER(AGENCY_GROUP) LIKE '%STARR%'
OR UPPER(AGENCY_GROUP) LIKE '%STATE COMPENSATION%'
OR UPPER(AGENCY_GROUP) LIKE '%STATE FARM%'
OR UPPER(AGENCY_GROUP) LIKE '%STATE INS FUND%'
OR UPPER(AGENCY_GROUP) LIKE '%SWISS REINS%'
OR UPPER(AGENCY_GROUP) LIKE '%TEXAS FARM BUREAU%'
OR UPPER(AGENCY_GROUP) LIKE '%TN FARMERS%'
OR UPPER(AGENCY_GROUP) LIKE '%TOKIO MARINE%'
OR UPPER(AGENCY_GROUP) LIKE '%TRAVELERS%'
OR UPPER(AGENCY_GROUP) LIKE '%TRUPANION%'
OR UPPER(AGENCY_GROUP) LIKE '%TX MUTUAL%'
OR UPPER(AGENCY_GROUP) LIKE '%UNITED FIRE%'
OR UPPER(AGENCY_GROUP) LIKE '%UNIVERSAL%'
OR UPPER(AGENCY_GROUP) LIKE '%USAA%'
OR UPPER(AGENCY_GROUP) LIKE '%UTICA%'
OR UPPER(AGENCY_GROUP) LIKE '%WEST BEND%'
OR UPPER(AGENCY_GROUP) LIKE '%WESTERN NATL%'
OR UPPER(AGENCY_GROUP) LIKE '%WESTFIELD%'
OR UPPER(AGENCY_GROUP) LIKE '%XL AMERICA%'
OR UPPER(AGENCY_GROUP) LIKE '%ZURICH%'
OR UPPER(AGENCY_GROUP) LIKE 'ALFA%'
THEN 'Captive'
END Agency_type_Name,
-- MAX_BY(Agency_type_Name, CASE WHEN Agency_type_Name = 'Captive' THEN 1 WHEN Agency_type_Name = 'Preferred' THEN 2 WHEN Agency_type_Name = 'Franchise' THEN 3 WHEN Agency_type_Name = 'Broker' THEN 4 WHEN Agency_type_Name = 'Health' THEN 5 WHEN Agency_type_Name = 'Life' THEN 6 WHEN Agency_type_Name = 'Financial Services' THEN 7 ELSE 8 END) OVER(PARTITION BY AGENCY_GROUP, STATE) Agency_type_Name,

SUM(CNT_AGENTS) OVER(PARTITION BY AGENCY_GROUP, STATE) AGENT_CNT,
SUM(PNCLICENSEAGENT_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) PNCLICENSEAGENT_CNT,
SUM(HEALTHLICENSEAGENT_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) HEALTHLICENSEAGENT_CNT,
SUM(LIFELICENSEAGENT_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) LIFELICENSEAGENT_CNT,
SUM(CAPTIVE_CARRIER_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) CAPTIVE_CARRIER_CNT,
SUM(PREFERRED_CARRIER_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) PREFERRED_CARRIER_CNT,
SUM(HEALTH_CARRIER_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) HEALTH_CARRIER_CNT,
SUM(LIFE_CARRIER_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) LIFE_CARRIER_CNT,
SUM(OTHER_CARRIER_CNT) OVER(PARTITION BY AGENCY_GROUP, STATE) OTHER_CARRIER_CNT,

--MAX(KEY_WORD_SEARCH) OVER(PARTITION BY AGENCY_GROUP, STATE) KEY_WORD_SEARCH, 
MIN_BY(CARRIER_1, CASE WHEN CARRIER_TYPE_1 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_1 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_1 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_1 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_1, 
MIN_BY(CARRIER_2, CASE WHEN CARRIER_TYPE_2 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_2 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_2 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_2 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_2, 
MIN_BY(CARRIER_3, CASE WHEN CARRIER_TYPE_3 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_3 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_3 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_3 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_3, 
MIN_BY(CARRIER_4, CASE WHEN CARRIER_TYPE_4 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_4 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_4 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_4 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_4, 
MIN_BY(CARRIER_5, CASE WHEN CARRIER_TYPE_5 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_5 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_5 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_5 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_5, 
MIN_BY(CARRIER_6, CASE WHEN CARRIER_TYPE_6 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_6 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_6 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_6 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_6, 
MIN_BY(CARRIER_7, CASE WHEN CARRIER_TYPE_7 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_7 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_7 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_7 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_7, 
MIN_BY(CARRIER_8, CASE WHEN CARRIER_TYPE_8 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_8 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_8 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_8 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_8, 
MIN_BY(CARRIER_9, CASE WHEN CARRIER_TYPE_9 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_9 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_9 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_9 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_9, 
MIN_BY(CARRIER_10, CASE WHEN CARRIER_TYPE_10 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_10 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_10 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_10 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_10,

MIN_BY(CARRIER_TYPE_1, CASE WHEN CARRIER_TYPE_1 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_1 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_1 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_1 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_1, 
MIN_BY(CARRIER_TYPE_2, CASE WHEN CARRIER_TYPE_2 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_2 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_2 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_2 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_2, 
MIN_BY(CARRIER_TYPE_3, CASE WHEN CARRIER_TYPE_3 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_3 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_3 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_3 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_3, 
MIN_BY(CARRIER_TYPE_4, CASE WHEN CARRIER_TYPE_4 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_4 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_4 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_4 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_4, 
MIN_BY(CARRIER_TYPE_5, CASE WHEN CARRIER_TYPE_5 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_5 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_5 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_5 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_5, 
MIN_BY(CARRIER_TYPE_6, CASE WHEN CARRIER_TYPE_6 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_6 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_6 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_6 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_6, 
MIN_BY(CARRIER_TYPE_7, CASE WHEN CARRIER_TYPE_7 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_7 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_7 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_7 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_7, 
MIN_BY(CARRIER_TYPE_8, CASE WHEN CARRIER_TYPE_8 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_8 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_8 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_8 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_8, 
MIN_BY(CARRIER_TYPE_9, CASE WHEN CARRIER_TYPE_9 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_9 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_9 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_9 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_9, 
MIN_BY(CARRIER_TYPE_10, CASE WHEN CARRIER_TYPE_10 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_10 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_10 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_10 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_TYPE_10, 

MIN_BY(CARRIER_1_GROUP, CASE WHEN CARRIER_TYPE_1 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_1 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_1 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_1 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_1_GROUP, 
MIN_BY(CARRIER_2_GROUP, CASE WHEN CARRIER_TYPE_2 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_2 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_2 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_2 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_2_GROUP, 
MIN_BY(CARRIER_3_GROUP, CASE WHEN CARRIER_TYPE_3 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_3 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_3 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_3 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_3_GROUP, 
MIN_BY(CARRIER_4_GROUP, CASE WHEN CARRIER_TYPE_4 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_4 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_4 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_4 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_4_GROUP, 
MIN_BY(CARRIER_5_GROUP, CASE WHEN CARRIER_TYPE_5 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_5 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_5 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_5 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_5_GROUP, 
MIN_BY(CARRIER_6_GROUP, CASE WHEN CARRIER_TYPE_6 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_6 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_6 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_6 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_6_GROUP, 
MIN_BY(CARRIER_7_GROUP, CASE WHEN CARRIER_TYPE_7 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_7 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_7 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_7 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_7_GROUP, 
MIN_BY(CARRIER_8_GROUP, CASE WHEN CARRIER_TYPE_8 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_8 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_8 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_8 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_8_GROUP, 
MIN_BY(CARRIER_9_GROUP, CASE WHEN CARRIER_TYPE_9 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_9 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_9 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_9 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_9_GROUP, 
MIN_BY(CARRIER_10_GROUP, CASE WHEN CARRIER_TYPE_10 = 'CAPTIVE' THEN 1 WHEN CARRIER_TYPE_10 = 'PREFERRED' THEN 2 WHEN CARRIER_TYPE_10 = 'HEALTH' THEN 3 WHEN CARRIER_TYPE_10 = 'LIFE' THEN 4 ELSE 5 END) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_10_GROUP,
--select *,
MAX_BY(carrier_list, CARRIER_COUNT) OVER(PARTITION BY AGENCY_GROUP, STATE) carrier_list,
MAX(CARRIER_COUNT) OVER(PARTITION BY AGENCY_GROUP, STATE) CARRIER_COUNT,
MAX_BY(EMAIL_DOMAIN_LIST, LENGTH(EMAIL_DOMAIN_LIST)) OVER(PARTITION BY AGENCY_GROUP, STATE) EMAIL_DOMAIN_LIST,
MAX_BY(DBANAME_LIST, LENGTH(DBANAME_LIST)) OVER(PARTITION BY AGENCY_GROUP, STATE) DBANAME_LIST,
MAX_BY(FIRMNAME_LIST, LENGTH(FIRMNAME_LIST)) OVER(PARTITION BY AGENCY_GROUP, STATE) FIRMNAME_LIST,
MAX_BY(WEBSITE_LIST, LENGTH(WEBSITE_LIST)) OVER(PARTITION BY AGENCY_GROUP, STATE) WEBSITE_LIST
from AGENCY_LIST_CARRIER_MAP
--where place_id = 'ChIJAQAfMnXvXIYRreSY4AIuChk'
;