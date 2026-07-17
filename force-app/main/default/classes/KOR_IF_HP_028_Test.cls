/*
* @description          : KOR_IF_HP_028 Test Class
* @author               : kdw0737@daeucna.com
* @date                 : 09-02-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kdw0737@daeucna.com     09/02/2025      Initial Version
*/
@isTest
private class KOR_IF_HP_028_Test {

    @isTest
    static void upsertProduct() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();

        Map<String, Object> product1 = new Map<String, Object>{
            'product_code'        => 'P-001',
            'product_name'        => '후원 상품 1',
            'product_name_eng'    => 'Donation Product 1',
            'category_code'       => 'C-100',
            'category_name'       => '교육',
            'price'               => '10000',
            'product_explanation' => '첫 번째 테스트 상품입니다.',
            'isActive'            => 'true'
        };

        vo.addMap(new Map<String, Object>{
            'list_product' => new List<Object>{ product1 }
        });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_028().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'));
        System.assertEquals('성공', result.get('resultMessage'));

        List<KOR_inspired_Gift_Product__c> products = [
            SELECT KOR_Product_Code__c, KOR_Product_Name__c, KOR_Category_Code__c
            FROM KOR_inspired_Gift_Product__c
            WHERE KOR_Product_Code__c = 'P-001'
        ];

        System.assertEquals(1, products.size());
        System.assertEquals('후원 상품 1', products[0].KOR_Product_Name__c);
        System.assertEquals('C-100', products[0].KOR_Category_Code__c);
    }

    @isTest
    static void upsertProduct_update() {
        // given
        KOR_inspired_Gift_Product__c existProduct = new KOR_inspired_Gift_Product__c(
            KOR_Product_Code__c = 'P-002',
            KOR_Product_Name__c = '기존 상품',
            KOR_Is_Active__c = false
        );
        insert existProduct;

        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        Map<String, Object> productUpdate = new Map<String, Object>{
            'product_code'        => 'P-002',
            'product_name'        => '업데이트된 상품',
            'product_name_eng'    => 'Updated Product',
            'category_code'       => 'C-200',
            'category_name'       => '보건',
            'price'               => '20000',
            'product_explanation' => '업데이트된 설명',
            'isActive'            => 'true'
        };
        vo.addMap(new Map<String, Object>{ 'list_product' => new List<Object>{ productUpdate } });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_028().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('00', result.get('resultCode'));
        System.assertEquals('성공', result.get('resultMessage'));

        List<KOR_inspired_Gift_Product__c> updated = [
            SELECT KOR_Product_Code__c, KOR_Product_Name__c, KOR_Category_Code__c, KOR_Is_Active__c
            FROM KOR_inspired_Gift_Product__c
            WHERE KOR_Product_Code__c = 'P-002'
        ];
        System.assertEquals('업데이트된 상품', updated[0].KOR_Product_Name__c);
        System.assertEquals('C-200', updated[0].KOR_Category_Code__c);
        System.assertEquals(true, updated[0].KOR_Is_Active__c);
    }

    @isTest
    static void upsertProduct_noRecords() {
        // given
        KOR_IF_ValueObject vo = new KOR_IF_ValueObject();
        vo.addMap(new Map<String, Object>{ 'list_product' => new List<Object>() });

        // when
        System.Test.startTest();
        Map<String, Object> result = new KOR_IF_HP_028().execute(vo, new List<String>());
        System.Test.stopTest();

        // then
        System.assertEquals('01', result.get('resultCode'));
        System.assertEquals('upsert할 대상이 없습니다.', result.get('resultMessage'));
    }
}