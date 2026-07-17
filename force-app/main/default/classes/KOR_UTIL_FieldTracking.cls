public with sharing class KOR_UTIL_FieldTracking {

    static final String TRACK_FIELD_SET_NAME = 'HistoryTrackingFieldSet'; 
    static final String COLUNM_SET_NAME = 'Related_List_Column_Set'; 


    @AuraEnabled
    public static Map<String, Object> getInitData(Id recordId){
        String sObjectAPIName = recordId.getSObjectType().getDescribe().getName();
        String sObjectLabel   = recordId.getSObjectType().getDescribe().getLabel();
        
        List<Column>  listColumn = getColumns('KOR_Field_Tracking__c');
        List<KOR_Field_Tracking__c> listData = getFieldTrackList(recordId, sObjectAPIName);

        Map<String, Object> result = new Map<String, Object>{
              'listColumn'     => listColumn
            , 'listData'       => listData
            , 'sObjectAPIName' => sObjectAPIName
            , 'sObjectLabel'   => sObjectLabel
        };

        return result;
    }

    private static List<Column> getColumns(String sObjectAPIName) {
        List<Column> listColumnFields = new List<Column>();
        Column col = new Column();

        for (Schema.FieldSetMember field_member : getFieldSet(sObjectAPIName, COLUNM_SET_NAME)) {
            col = new Column();
            col.label = field_member.getLabel();
            col.fieldName = field_member.getFieldPath();
            listColumnFields.add(col);
        }

        return listColumnFields;
    }

    private static List<KOR_Field_Tracking__c> getFieldTrackList(Id recordId, String sObjectAPIName) {
        
        List<KOR_Field_Tracking__c> listResult = [
                SELECT Id , Name, KOR_Record_Id__c, KOR_Object_API_Name__c, KOR_SObject_Label__c, KOR_Field_API_Name__c, KOR_Field_Label__c, format(KOR_Modified_Date__c), KOR_Modifier__c, KOR_fm_Modifier__c, KOR_Original_Value__c, KOR_New_Value__c
                FROM   KOR_Field_Tracking__c
                WHERE  KOR_Record_Id__c = :recordId
                AND    KOR_Object_API_Name__c = :sObjectAPIName
                ORDER BY KOR_Modified_Date__c DESC
        ];
        String fieldLabel;
        
        for(KOR_Field_Tracking__c objTracking : listResult) {
            try {
                objTracking.KOR_Field_Label__c = Schema.getGlobalDescribe().get(objTracking.KOR_Object_API_Name__c).getDescribe().SObjectType.getDescribe().fields.getMap().get(objTracking.KOR_Field_API_Name__c).getDescribe().getLabel();
            }
            catch (Exception e) {
                system.debug('getFieldTrackList error \n' + e.getStackTraceString());
            }
        }

        return listResult;
    }

    public static void doFieldTrackingInsert(List<SObject> listNew, Map<Id, SObject> mapOld) {
        try {
            String sObjectAPIName = listNew.get(0).getSObjectType().getDescribe().getName();
            String sObjectLabel   = listNew.get(0).getSObjectType().getDescribe().getLabel();

            List<Schema.FieldSetMember> listFieldMember = getFieldSet(sObjectAPIName, TRACK_FIELD_SET_NAME);

            if(listFieldMember.isEmpty()){
                return; 
            }

            Boolean isInsert = (mapOld == null);
            Boolean isUpdate = (mapOld != null); 
            
            if(isInsert) {
                return; 
            }

            Map<String, Schema.FieldSetMember> mapFieldInfoByAPIName = new Map<String, Schema.FieldSetMember>();
            Map<String, Map<String, String>> mapPicklistLabelByValue = new Map<String, Map<String, String>>(); // {picklist_field_api_name : {picklist_value : picklist_label}}

            for (Schema.FieldSetMember field_member : listFieldMember) {
                mapFieldInfoByAPIName.put(field_member.getFieldPath(), field_member);
                // 픽리스트일 경우 처리
                if (field_member.getType() == Schema.DisplayType.Picklist || field_member.getType() == Schema.DisplayType.MultiPicklist) {
                    mapPicklistLabelByValue.put(field_member.getFieldPath(), getPicklistOptionLabelMap(sObjectAPIName, field_member.getFieldPath()));
                }
            }

            List<KOR_Field_Tracking__c> listFieldTrackingInsert = new List<KOR_Field_Tracking__c>();
            KOR_Field_Tracking__c newFieldTraking = new KOR_Field_Tracking__c();
            SObject oldObj = null;

            String fieldLabel = '';
            String fieldType  = '';
            // TODO String key로 만들어서 이중 for 문 처리 
            for(SObject newObj : listNew) {
                // 현재 트랜잭션이 Update일 경우, old 레코드를 세팅한다.
                oldObj = isUpdate ? mapOld.get((Id) newObj.get('Id')) : null;

                for(String fieldAPIName : mapFieldInfoByAPIName.keySet()) {

                    fieldLabel = mapFieldInfoByAPIName.get(fieldAPIName).getLabel();
                    fieldType  = String.valueOf(mapFieldInfoByAPIName.get(fieldAPIName).getType());
                    
                    newFieldTraking = new KOR_Field_Tracking__c();
                    
                    // 신규 레코드이면서 변경이력 적재 대상 필드 값이 존재할 경우 처리한다. 
                    if(isInsert && newObj.get(fieldAPIName) != null) { 
                        newFieldTraking.KOR_New_Value__c = String.valueOf(newObj.get(fieldAPIName));
                    }
                    // 업데이트 레코드인 경우 처리한다. 
                    else if(isUpdate) {
                        // 대상 필드가 변경되지 않았을 경우
                        if(oldObj.get(fieldAPIName) == null && newObj.get(fieldAPIName) == null) {
                            // 별도 처리하지 않는다.
                            continue;
                        }
                        // 기존 필드값이 존재하면서 신규 필드 값이 null일 경우
                        else if(newObj.get(fieldAPIName) == null) {
                            // 변경 전(KOR_Original_Value__c) 값만 적재한다.
                            newFieldTraking.KOR_Original_Value__c = String.valueOf(oldObj.get(fieldAPIName));
                        } 
                        // 기존 필드값이 null이면서 신규 필드 값이 존재할 경우
                        else if(oldObj.get(fieldAPIName) == null) {
                            // 변경 후(KOR_New_Value__c) 값만 적재한다.
                            newFieldTraking.KOR_New_Value__c = String.valueOf(newObj.get(fieldAPIName));
                        }
                        // 기존 필드값과 신규 필드 값이 모두 존재하면서 서로 다를 경우
                        else if(String.valueOf(newObj.get(fieldAPIName)) != String.valueOf(oldObj.get(fieldAPIName))){
                            // 변경 전(KOR_Original_Value__c)과 변경 후(KOR_New_Value__c) 값을 모두 적재한다. 
                            newFieldTraking.KOR_New_Value__c = String.valueOf(newObj.get(fieldAPIName));
                            newFieldTraking.KOR_Original_Value__c = String.valueOf(oldObj.get(fieldAPIName));
                        }                
                    }

                    if(String.isNotBlank(newFieldTraking.KOR_New_Value__c) || String.isNotBlank(newFieldTraking.KOR_Original_Value__c)) {

                        newFieldTraking.Name = String.valueOf(newObj.get('Id'));  
                        // 개체 API명
                        newFieldTraking.KOR_Record_Id__c = newFieldTraking.Name;
                        // 개체 API명
                        newFieldTraking.KOR_Object_API_Name__c = sObjectAPIName;  
                        // 개체 라벨명
                        newFieldTraking.KOR_SObject_Label__c = sObjectLabel;   
                        // 필드 API명  
                        newFieldTraking.KOR_Field_API_Name__c = fieldAPIName;   
                        // 필드 라벨명  
                        newFieldTraking.KOR_Field_Label__c = fieldLabel; 
                        // 필드 유형형  
                        newFieldTraking.KOR_Field_Type__c = fieldType; 
                        //변경일시
                        newFieldTraking.KOR_Modified_Date__c = DateTime.now();
                        // 변경자
                        newFieldTraking.KOR_Modifier__c = UserInfo.getUserId(); 
                        // For debug

                        if(mapPicklistLabelByValue.get(newFieldTraking.KOR_Field_API_Name__c) != null && mapPicklistLabelByValue.get(newFieldTraking.KOR_Field_API_Name__c).size() > 0) {
                            
                            if(String.isNotBlank(newFieldTraking.KOR_Original_Value__c)) {
                                newFieldTraking.KOR_Original_Value__c = getPicklistLabel(newFieldTraking.KOR_Original_Value__c, mapPicklistLabelByValue.get(newFieldTraking.KOR_Field_API_Name__c));
                            }

                            if(String.isNotBlank(newFieldTraking.KOR_New_Value__c)) {
                                newFieldTraking.KOR_New_Value__c = getPicklistLabel(newFieldTraking.KOR_New_Value__c, mapPicklistLabelByValue.get(newFieldTraking.KOR_Field_API_Name__c));
                            }
                        }

                        
                        listFieldTrackingInsert.add(newFieldTraking);
                    }
                }
            }

            if(!listFieldTrackingInsert.isEmpty()) {
                insert listFieldTrackingInsert;
            }
        } catch (Exception e) {
            system.debug('doFieldTrackingInsert error \n' + e.getStackTraceString());
        }
    }
    
    private static List<Schema.FieldSetMember> getFieldSet(String sObjectAPIName, String fieldSetName){
        Schema.FieldSet targetFieldSet = Schema.getGlobalDescribe().get(sObjectAPIName).getDescribe().FieldSets.getMap().get(fieldSetName);
        return targetFieldSet != null ? targetFieldSet.getFields() : null;
    }

    private static Map<String, String> getPicklistOptionLabelMap(String sObjectAPIName, String fieldAPIName) {
        Map<String, String> mapPicklistLabelByValue = new Map<String, String>();

        List<Schema.Picklistentry> fieldResult = Schema.getGlobalDescribe().get(sObjectAPIName).getDescribe().fields.getMap().get(fieldAPIName).getDescribe().getPicklistValues();

        for(Schema.Picklistentry pickEntry : fieldResult) {
            mapPicklistLabelByValue.put(pickEntry.getValue(), pickEntry.getLabel());
        }
        
        // for(Schema.Picklistentry : fieldResult) {
        //     mapPicklistLabelByValue.put(picklistEntry.getValue(), picklistEntry.getLabel());
        // }
        return mapPicklistLabelByValue;

    }

    private static String getPicklistLabel(String strPicklistValue, Map<String, String> mapPicklistLabelByValue) {
        List<String> listPicklistValues = new List<String>();
        listPicklistValues = strPicklistValue.split(';');

        String result = '';
        String pickLabel = '';

        for(String pickVal : listPicklistValues) {
            pickLabel = mapPicklistLabelByValue.get(pickVal);
            if(String.isNotBlank(pickLabel)) {
                result += (pickLabel + ';');
            }
        }

        return result; 
    }

    public class Column {
        public Column(){}
        @AuraEnabled public String label;
        @AuraEnabled public String fieldName;
    }
}