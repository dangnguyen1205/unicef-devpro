/*
* @description          : custom Exception Class
* @author               : kiyul.kim@daeucna.com
* @date                 : 08-07-2025
* VERSION              AUTHOR                DATE          Description
*   1.0         kiyul.kim@daeucna.com     08/07/2025      Initial Version
*/
public interface KOR_IF_UserInterface {

    Map<String, Object> execute(KOR_IF_ValueObject vo, List<String> log_list);
    
}