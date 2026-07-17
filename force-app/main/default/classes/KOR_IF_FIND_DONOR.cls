@RestResource(urlMapping='/UNICEF/find-donor')
global without sharing class KOR_IF_FIND_DONOR {
    
    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json; charset=UTF-8');
        
        String sponsorType = req.params.get('donor_type') == 'P' ? 'IN' : 'CO';
        String sponsorCode = req.params.get('juminno');
        
        // Return structure
        Map<String, Object> responseWrapper = new Map<String, Object>();
        Map<String, Object> recordset = new Map<String, Object>();
        
        if (String.isBlank(sponsorCode) || String.isBlank(sponsorType)) {
            responseWrapper.put('result_code', '0012');
            responseWrapper.put('recordset', emptyRecordset());
            res.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            return;
        }
        
        // Base fields
        String baseQuery = 
            'SELECT Id, LastName, Email, Fax, ' +
            'sescore__Supporter_Id__c, KOR_Donor_Type__c, ' +
            'KOR_Address__c, KOR_Detail_Address__c, ' +
            'sescore__Mail_Consent__c, sescore__Email_Consent__c ' +
            'FROM Contact ';
        
        // Choose filter field dynamically
        String filterField = (sponsorType == 'IN') 
            ? 'KOR_ResidentRegistrationNumber_Encrypted__c' 
            : 'KOR_Business_Number__c';
        
        // Build dynamic SOQL
        String soql = baseQuery +
            'WHERE ' + filterField + ' = :sponsorCode ' +
            'AND KOR_Donor_Type__c = :sponsorType';
        
        List<Contact> contactRec = Database.query(soql);
        
        if (contactRec.isEmpty()) {
            // 결과 없음
            responseWrapper.put('result_code', '0012');
            responseWrapper.put('recordset', emptyRecordset());
        } else if (contactRec.size() > 1) {
            // 1개 이상
            responseWrapper.put('result_code', '0011');
            responseWrapper.put('recordset', emptyRecordset());
        } else {
            Contact c = contactRec[0];
            responseWrapper.put('result_code', '0000');
            
            String fullAddress = (c.KOR_Address__c != null ? c.KOR_Address__c : '') +
                (c.KOR_Detail_Address__c != null ? ' ' + c.KOR_Detail_Address__c : '');
            
            recordset.put('donor_id', c.sescore__Supporter_Id__c);
            recordset.put('sponsor_name', c.LastName);
            recordset.put('sponsor_address', fullAddress);
            recordset.put('sponsor_email', c.Email);
            recordset.put('sponsor_fax', c.Fax);
            recordset.put('sponsor_address_enable', c.sescore__Mail_Consent__c);
            recordset.put('sponsor_email_enable', c.sescore__Email_Consent__c);
            recordset.put('sponsor_fax_enable', 'N'); // no mapped field
            
            responseWrapper.put('recordset', recordset);
        }
        
        res.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
            

    }
    
    private static Map<String, Object> emptyRecordset() {
        return new Map<String, Object>{
            'donor_id' => '',
            'sponsor_name' => '',
            'sponsor_address' => '',
            'sponsor_email' => '',
            'sponsor_fax' => '',
            'sponsor_address_enable' => '',
            'sponsor_email_enable' => '',
            'sponsor_fax_enable' => ''
        };
    }
}