public with sharing class KOR_CONT_AddressSearchController {
    
    @AuraEnabled
    public static Map<String, Object> getAddressInfo(Id recordId, List<String> fieldList){

        Map<String, Object> result = new Map<String, Object>();

        String sObjApiName = recordId.getSobjectType().getDescribe().getName();
        String strQuery = '';
        strQuery += ' SELECT Id, ' + String.join(fieldList, ', ');
        strQuery += ' FROM ' + sObjApiName;
        strQuery += ' WHERE Id =:recordId';
        system.debug('strQuery : ' + strQuery);

        List<SObject> listTarget = Database.query(strQuery);
        
        result.put('addressInfo', listTarget.get(0));
        result.put('mapFieldLabel', getLabelMap());
        
        return result;
    }

    private static Map<String, String> getLabelMap() {
        Map<String, String> mapFieldLabel = new Map<String, String>{
              'zipCode' => Schema.Contact.SObjectType.getDescribe().fields.getMap().get('KOR_Zip_Code__c').getDescribe().getLabel()
            , 'address' => Schema.Contact.SObjectType.getDescribe().fields.getMap().get('KOR_Address__c').getDescribe().getLabel()
            , 'detailAddress' => Schema.Contact.SObjectType.getDescribe().fields.getMap().get('KOR_Detail_Address__c').getDescribe().getLabel()
        };
        return mapFieldLabel;
    }

    // ===========================
    // (신규) 현재 페이지 모드 확정    25.08.29 박호연
    // ===========================
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getInitContext(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('recordId가 누락되었습니다.');
        }
        String apiName = recordId.getSObjectType().getDescribe().getName();

        Map<String, String> mapObjApiName = new Map<String, String>{
                'sObjApiName' => apiName,
                'mode'        => 'CONTACT'
        };

        if (apiName == 'KOR_Certificate_Issuerance_History__c') {
            mapObjApiName.put('mode', 'CERTIFICATE');
            KOR_Certificate_Issuerance_History__c objCertificate = [
                    SELECT Id, KOR_Contact__c
                    FROM KOR_Certificate_Issuerance_History__c
                    WHERE Id = :recordId
                    LIMIT 1
            ];
            if (objCertificate.KOR_Contact__c != null) {
                mapObjApiName.put('contactId', (String) objCertificate.KOR_Contact__c);
            }
        } else if(apiName == 'KOR_Temp_Pledge__c') {
            mapObjApiName.put('mode', 'TEMP_PLEDGE');
            KOR_Temp_Pledge__c objTempPledge = [
                    SELECT Id, KOR_Contact__c
                    FROM KOR_Temp_Pledge__c
                    WHERE Id = :recordId
                    LIMIT 1
            ];
            if(objTempPledge.KOR_Contact__c != null) {
                mapObjApiName.put('contactId', (String) objTempPledge.KOR_Contact__c);
            }
        }
        return mapObjApiName;
    }

    @AuraEnabled
    public static SObject updateAddress(Id recordId, Map<String, Map<String, String>> paramMap){
        system.debug('updateAddress paramMap : ' + paramMap);
        // paramMap sample : {'zipCodeApiName' : {'fieldApi' : 'KOR_Zip_Code__c', 'fieldValue' : '경기도 양주시 oooo, oooo'}};
        String sObjApiName = recordId.getSobjectType().getDescribe().getName();   // get current sobject name
        SObject updateRecord = (SObject) Type.forName(sObjApiName).newInstance(); // get new sobjec instance by api name
        
        updateRecord.put('Id', recordId);

        // 현재 레코드의 필드 맵(존재 여부 체크용)
        Schema.DescribeSObjectResult resultSobject = recordId.getSObjectType().getDescribe();
        Map<String, Schema.SObjectField> fieldMap = resultSobject.fields.getMap();

        for(String strKey : paramMap.keySet()) {
            Map<String, String> valueMap = paramMap.get(strKey);
//            if(valueMap != null) {
//                updateRecord.put(valueMap.get('fieldApi'), valueMap.get('fieldValue'));
//            }
            if (valueMap == null) continue;

            String fieldApi   = valueMap.get('fieldApi');
            String fieldValue = valueMap.get('fieldValue');

            // 집배코드는 아래에서 별도 계산, 플래그 키 무시
            if (fieldApi == 'KOR_Delivery_Area_Code__c' || fieldApi == '__flag') continue;

            if (!String.isBlank(fieldApi) && fieldMap.containsKey(fieldApi)) {
                updateRecord.put(fieldApi, fieldValue);
            }
        }
        
//        if(paramMap.get('deliveryCode') != null) {
//            String zipCode = paramMap.get('zipCode').get('fieldValue');
//            String address = paramMap.get('address').get('fieldValue');
//
//            Map<String, String> valueMap = paramMap.get('deliveryCode');
//            updateRecord.put(valueMap.get('fieldApi'), getPostDeliveryCode(zipCode, address));
//        }
        // 집배코드: 현재 sObject에 필드가 있을 때만 계산/반영
        if (paramMap.containsKey('deliveryCode')) {
            Map<String, String> mapDeliveryCode = paramMap.get('deliveryCode');
            if (mapDeliveryCode != null) {
                String delvFieldApi = mapDeliveryCode.get('fieldApi');
                String zipCode = paramMap.containsKey('zipCode') ? paramMap.get('zipCode').get('fieldValue') : null;
                String address = paramMap.containsKey('address') ? paramMap.get('address').get('fieldValue') : null;

                if (fieldMap.containsKey(delvFieldApi) && (!String.isBlank(zipCode) || !String.isBlank(address))) {
                    updateRecord.put(delvFieldApi, getPostDeliveryCode(zipCode, address));
                } else {
                    // 주소 삭제 등으로 zip/address가 비면 집배코드도 null로 초기화
                    updateRecord.put(delvFieldApi, null);
                }
            }
        }

        System.debug('updateAddress() updateRecord : ' + updateRecord);

        // ===== 추가: CERTIFICATE 모드 + 체크박스 ON이면 연결 Contact 동기화 =====
        // 플래그 파싱
        String mode   = null;
        String selectedTarget = null;
        Boolean syncBasicAlso = false;

        if (paramMap.containsKey('mode'))              mode   = paramMap.get('mode').get('fieldValue');
        mode = String.isBlank(mode) ? 'CONTACT' : mode.trim().toUpperCase();

        if (paramMap.containsKey('selectedTarget'))    selectedTarget = paramMap.get('selectedTarget').get('fieldValue');
        selectedTarget = String.isBlank(selectedTarget) ? 'BASIC' : selectedTarget.trim().toUpperCase(); // BASIC | MAILING | BOTH

        syncBasicAlso = (paramMap.containsKey('syncBasicAlso') && paramMap.get('syncBasicAlso') != null)
                        ? 'true'.equalsIgnoreCase(paramMap.get('syncBasicAlso').get('fieldValue')) : false;

        List<SObject> listUpdate = new List<SObject>();
        listUpdate.add(updateRecord); // 항상 현재 레코드는 업데이트

        if ('CERTIFICATE' == mode && syncBasicAlso == true && sObjApiName == 'KOR_Certificate_Issuerance_History__c') {
            // 연결된 Contact 조회
            KOR_Certificate_Issuerance_History__c objCertificate =
                [SELECT Id, KOR_Contact__c
                FROM KOR_Certificate_Issuerance_History__c
                WHERE Id = :recordId
                LIMIT 1];

            if (objCertificate.KOR_Contact__c != null) {
                Contact updateContact = new Contact(Id = objCertificate.KOR_Contact__c);

                // 선택 대상에 따라 Contact 필드 세팅
                if (selectedTarget == 'BASIC' || selectedTarget == 'BOTH') {
                    // 기본주소(커스텀)
                    if (paramMap.get('address')       != null) updateContact.put('KOR_Address__c',        paramMap.get('address').get('fieldValue'));
                    if (paramMap.get('detailAddress') != null) updateContact.put('KOR_Detail_Address__c', paramMap.get('detailAddress').get('fieldValue'));
                    if (paramMap.get('zipCode')       != null) updateContact.put('KOR_Zip_Code__c',       paramMap.get('zipCode').get('fieldValue'));

                    // 집배코드(우편/주소 기반)
                    String zip = (paramMap.get('zipCode') != null) ? paramMap.get('zipCode').get('fieldValue') : null;
                    String address = (paramMap.get('address') != null) ? paramMap.get('address').get('fieldValue') : null;
                    if (!String.isBlank(zip) || !String.isBlank(address)) {
                        updateContact.put('KOR_Delivery_Area_Code__c', getPostDeliveryCode(zip, address));
                    } else {
                        // 증명서에서 삭제 + 체크박스=true → Contact 집배코드도 null로 초기화
                        updateContact.put('KOR_Delivery_Area_Code__c', null);
                    }
                }
                if (selectedTarget == 'MAILING' || selectedTarget == 'BOTH') {
                    // 발송주소(커스텀)
                    if (paramMap.get('mailingAddress') != null) updateContact.put('KOR_Mailing_Address__c',        paramMap.get('mailingAddress').get('fieldValue'));
                    if (paramMap.get('mailingDetail')  != null) updateContact.put('KOR_Mailing_Address_Detail__c', paramMap.get('mailingDetail').get('fieldValue'));
                    if (paramMap.get('mailingZip')     != null) updateContact.put('KOR_Mailing_Zip_Code__c',       paramMap.get('mailingZip').get('fieldValue'));
                }

                listUpdate.add(updateContact);
            }
        }

        update listUpdate;

        return updateRecord;
    }

    // TODO 집배코드 조회
    public static String getPostDeliveryCode(String zipCode, String mainAddress) { 
        
        if(String.isBlank(zipCode) || String.isBlank(mainAddress)) {
            return null;
        }

        String result = null;
       
        Http http = new Http();
        HttpRequest  request  = new HttpRequest();
        HttpResponse response = new HttpResponse();
        String addr = EncodingUtil.urlEncode(mainAddress, 'UTF-8');

        request.setMethod('GET');
        request.setTimeOut(120000);
        request.setEndPoint('http://biz.epost.go.kr/KpostPortal/openapi?regkey=c617b71d9b4a27f281634018695890&target=delivArea&zip=' + zipCode +'&option=001&mdiv=1&addr=' + addr);
        request.setHeader('Content-Type', 'application/json; charset=UTF-8');
        request.setHeader('Accept', 'application/xml');
        response = http.send(request);

        String encoded = EncodingUtil.urlEncode(response.getBody(),'UTF-8');
        encoded = encoded.replaceAll('%3C%21%5BCDATA%5B',''); // i.e. '<![CDATA['
        encoded = encoded.replaceAll('%5D%5D%3E',''); // i.e. ']]>'
        String resultXML = EncodingUtil.urlDecode(encoded,'UTF-8');

        Map<String, Object> mapResult = xmlToMap(resultXML);

        system.debug('mapResult : '+ mapResult);

        if(mapResult.get('result') != null) {
            system.debug('mapResult : '+ mapResult);
            String strMapResult = JSON.serialize(mapResult.get('result'));
            Map<String, String> valueMap = (Map<String, String>) JSON.deserialize(strMapResult, Map<String, String>.class);
            result = valueMap.get('printAreaCd');
        }

        return result;
    }

    //method to initiate recursive parsing of XML stream
    public static Map<String, Object> xmlToMap(String xml){
        //initialzing XML document
        Dom.Document doc = new Dom.Document();
        doc.load(xml);
        //getting the root element and parsing it recursively
        Dom.XMLNode root = doc.getRootElement();
        Object temp = parse(root);
        //map to store parsed data
        Map<String, Object> jsonResult = new Map<String, Object>{root.getName() => temp};
        //result map having data from the XML string as a map
        return jsonResult;
    }

    
    //method to recursively parse child nodes from XML document
    private static Object parse(Dom.XMLNode node){
        //map to store data of current XML node
        Map<String, Object> jsonResult = new Map<String, Object>();
        //getting list of child elements
        List<Dom.XMLNode> children = node.getChildElements();
        //if no child elements found, we simply return the text value
        if(children.isEmpty()){
            return node.getText();
        }

        //map to store occurence count of child elements against their names       
        Map<String, Integer> nodeNameCount = new Map<String, Integer>();
        //iterating over child elements and populating the count in map
        for(Dom.XMLNode child : children){
            String nodeName = child.getName();
            if(!nodeNameCount.containsKey(child.getName())){
                nodeNameCount.put(nodeName, 0);
            }

            Integer oldCount = nodeNameCount.get(nodeName);
            nodeNameCount.put(nodeName, oldCount + 1);
        }
        
        //iterating over child elements and parsing them recursively
        for(Dom.XMLNode child : children) {
        
            Object temp = parse(child);
            String nodeName = child.getName();
            
            //checking if this child is an array 
            Boolean childIsArray = (nodeNameCount.get(nodeName) > 1);
            //if child is array, save the values as array, else as strings. 
            if(childIsArray) {  
                
                if(jsonResult.get(nodeName) == null){
                    jsonResult.put(nodeName, new List<Object>{ temp });
                }
                else{
                    List<Object> tempList = (List<Object>)jsonResult.get(nodeName);
                    tempList.add(temp);
                    jsonResult.put(nodeName, tempList);
                }
               
            }
            else {
                jsonResult.put(nodeName, temp);
            }
        }
        //result map for current node
        return jsonResult;
    }

}