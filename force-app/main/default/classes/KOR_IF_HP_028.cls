/*
* @description          : Retrieve donor card news output information.
* @author               : kiyul.kim@daeucna.com
* @date                 : 08-20-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kiyul.kim@daeucna.com     08/27/2025      Initial Version
*/

public with sharing class KOR_IF_HP_028 implements KOR_IF_UserInterface{
    
    public KOR_IF_HP_028() {}

    public class UserDefineException extends Exception {}

    public Map<String, Object> execute(KOR_IF_ValueObject inputVo, List<String> logger) {
        Map<String, Object> rstMap = new Map<String, Object>(); // result
        SavePoint sp    = DataBase.setSavePoint();

        KOR_IF_ValueRow vo = inputVo.getValueRow(0);
        List<Object> dataList = (List<Object>)vo.get('list_product');

        try{
            List<KOR_inspired_Gift_Product__c> upsert_inspiredGift_list = new List<KOR_inspired_Gift_Product__c>();

            for(Object data : dataList){

                KOR_inspired_Gift_Product__c inspiredGift = new KOR_inspired_Gift_Product__c();
                
                Map<String, Object> dataMap = (Map<String, Object>) data;

                inspiredGift.KOR_Product_Code__c = KOR_IF_MetaDataHelper.getString2Object(dataMap.get('product_code'));
                inspiredGift.KOR_Product_Name__c = KOR_IF_MetaDataHelper.getString2Object(dataMap.get('product_name'));
                inspiredGift.KOR_Product_Name_Eng__c = KOR_IF_MetaDataHelper.getString2Object(dataMap.get('product_name_eng'));
                inspiredGift.KOR_Category_Code__c = KOR_IF_MetaDataHelper.getString2Object(dataMap.get('category_code'));
                inspiredGift.KOR_Category_Name__c = KOR_IF_MetaDataHelper.getString2Object(dataMap.get('category_name'));
                inspiredGift.KOR_Price__c = KOR_IF_MetaDataHelper.getDecimal2String(KOR_IF_MetaDataHelper.getString2Object(dataMap.get('price')));
                inspiredGift.KOR_Product_Explanation__c = KOR_IF_MetaDataHelper.getString2Object(dataMap.get('product_explanation'));
                inspiredGift.KOR_Is_Active__c = KOR_IF_MetaDataHelper.getBoolean2String(KOR_IF_MetaDataHelper.getString2Object(dataMap.get('isActive')));

                upsert_inspiredGift_list.add(inspiredGift);
            }

            if(upsert_inspiredGift_list.size() > 0){
                upsert upsert_inspiredGift_list KOR_Product_Code__c; 

                rstMap.put('resultCode','00');
                rstMap.put('resultMessage','성공');
            }else{
                rstMap.put('resultCode','01');
                rstMap.put('resultMessage','upsert할 대상이 없습니다.');
            }
        }catch(Exception e){
            System.debug(e.getLineNumber());
            System.debug(e.getMessage());
            DataBase.rollback(sp);
            throw new UserDefineException('KOR_IF_HP_028 실행 중 오류: ' + e.getMessage());
        }

        return rstMap;
    }

}