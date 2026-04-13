@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection root'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define root view entity ZC_PRJ_HDR_007
  as projection on ZI_PRJ_HDR_007
{
  key project_id,
      project_name,
      start_date,
      end_date,
      status,

      status_criticality,   // 🔥 MUST ADD

      _Task
}
