-- Loads Oracle's prebuilt multilingual embedding model (about 80 MB) into the database as CLINIC_EMBED.
-- Run once as the app schema, after install_dbms_cloud.sh:
--   sql -name <dev connection> @scripts/setup/load_embedding_model.sql
-- The model runs inside the database: no API key, no internet after this download.
-- Link source: "Oracle Machine Learning AI models" page, linked from the AI Vector Search guide.
whenever sqlerror exit failure rollback
set serveroutput on define off feedback off
declare
   c_model constant varchar2(30) := 'CLINIC_EMBED';
   c_url   constant varchar2(500) := 'https://adwc4pm.objectstorage.us-ashburn-1.oci.customer-oci.com/p/3ZkNN9ORHrCvTFBx5wXh_UnWT5SkudyzqzOFWkEwcDW32yRA1ZbOF-qeG-KQK7ba/n/adwc4pm/b/OML-ai-models/o/multilingual_e5_small_augmented.zip';
   l_count pls_integer;
   l_zip   blob;
   l_files apex_zip.t_files;
   l_onnx  blob;
begin
   select count(*) into l_count from user_mining_models where model_name = c_model;
   if l_count > 0 then
      dbms_output.put_line(c_model || ' is already loaded');
      return;
   end if;

   l_zip   := dbms_cloud.get_object(object_uri => c_url);
   l_files := apex_zip.get_files(p_zipped_blob => l_zip);
   for i in 1 .. l_files.count loop
      if lower(l_files(i)) like '%.onnx' then
         l_onnx := apex_zip.get_file_content(p_zipped_blob => l_zip, p_file_name => l_files(i));
      end if;
   end loop;

   dbms_vector.load_onnx_model(
      model_name => c_model,
      model_data => l_onnx,
      metadata   => json('{"function":"embedding","embeddingOutput":"embedding","input":{"input":["DATA"]}}'));
   dbms_output.put_line(c_model || ' loaded, ' || round(dbms_lob.getlength(l_onnx) / 1024 / 1024) || ' MB');
end;
/
select vector_dimension_count(vector_embedding(clinic_embed using 'query: hello' as data)) as dimensions;
exit
