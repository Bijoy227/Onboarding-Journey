\echo '--- database'
select current_database();
\echo '--- wizard settings'
select "ID", "Enabled", "AiEnabled", "BrandsCanImport", "EnabledTargets", "BrandTargets" from "DataHub"."ImportWizardPlatformSettings" where not "Deleted";
\echo '--- module catalog rows that matter'
select "ID", "Slug", "Audience", "IsActive" from "Configuration"."Modules" where "Slug" in ('import-wizard', 'retail-sales-report', 'distributor-sales-report', 'data-upload-reporting') and not "Deleted" order by 2, 3;
\echo '--- ModuleAssignments columns'
select string_agg(column_name, ', ' order by ordinal_position) from information_schema.columns where table_schema = 'Configuration' and table_name = 'ModuleAssignments';
\echo '--- brands named like the pattern'
select o."ID", o."Name", o."Type", o."Status" from "Organization"."Organizations" o where o."Name" ilike 'rise%puff%' and not o."Deleted";
\echo '--- tables holding retailers and saved recipes'
select table_schema, table_name from information_schema.tables where table_name in ('Retailers') or (table_schema = 'DataHub' and table_name ilike '%recipe%') order by 1, 2;
\echo '--- CRM retailers named Whole Foods'
select "ID", "CorporateName" from "CRM"."Retailers" where "CorporateName" ilike '%whole foods%' and not "Deleted";
\echo '--- data sources'
select "ID", "Name", "Kind", "QuantityUnit", "Currency", "RetailerID", "IsActive" from "DataUpload"."DataSources" where not "Deleted" order by "Kind", "Name";
\echo '--- the brand modules of brands named like the pattern'
select o."Name", m."Slug", m."Audience", a."IsEnabled", a."BrandId", a."OrganizationID", a."ID" from "Configuration"."ModuleAssignments" a join "Configuration"."Modules" m on m."ID" = a."ModuleId" join "Organization"."Organizations" o on o."ID" = coalesce(a."BrandId", a."OrganizationID") where o."Name" ilike 'rise%puff%' and not a."Deleted" and m."Slug" in ('import-wizard', 'retail-sales-report', 'distributor-sales-report', 'data-upload-reporting') order by 2;
\echo '--- retail rows per brand and portal'
select "BrandID", "DataSourceID", "Level", count(*) as rows, round(sum("Dollars")::numeric, 2) as dollars, round(sum("Quantity")::numeric, 2) as quantity from "DataUpload"."RetailSalesRecords" group by 1, 2, 3;
\echo '--- retail uploads'
select "ID", "BrandID", "FileName", "RowsSaved", "RowsReplaced", "PeriodCount", "FirstPeriodStart", "LastPeriodEnd", "Deleted", "CreatedOn" from "DataUpload"."RetailSalesUploads" order by "CreatedOn";
