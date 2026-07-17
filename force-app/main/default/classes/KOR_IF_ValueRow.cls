/*
* @description          : Value ROW Class
* @author               : jonghyun.kim@daeucna.com
* @date                 : 08-07-2025
* VERSION              AUTHOR                DATE          Description
*   1.0        jonghyun.kim@daeucna.com   08/07/2020      Initial Version
*/
public class KOR_IF_ValueRow {
    private Map<String,Object> row = null;

	public KOR_IF_ValueRow() {
		row = new Map<String,Object>();
	}

	public KOR_IF_ValueRow(Map<String,Object> vmap) {
		row = vmap;
	}

	public KOR_IF_ValueRow(KOR_IF_ValueRow r) {
		row = r.getMap();
	}

	public KOR_IF_ValueRow cloneCopy() {
		return new KOR_IF_ValueRow(new Map<String,Object>(row));
	}

	public Map<String,Object> getMap() {
		return row;
    }

    /**
     * @description Key에 해당하는 String형의 Data를 가져온다.
     * @param key 가져올 값의 key
     * @return key에 해당하는 value
     */
    public String getString(String key) {
        Object obj = row.get(key);

        return String.valueOf(obj);
    }

    /**
     * @description Key에 해당하는 String형의 Data를 가져온다.
     *              해당 key가 존재하지 않거나, key의 value가 null일 경우에는 defaultValue를 반환한다.
     *              value가 배열 타입이라면 하부 데이터를 풀어서 문자열로 반환한다.
     * @param key 가져올 값의 key
     * @param defaultNullValue 리턴 값이 NULL일 경우 넘겨줘야 할 값
     * @return key에 해당하는 value
     */
    public String getString(String key, String defaultValue) {
        Object obj = row.get(key);
        
        return obj == null ? defaultValue : String.valueOf(obj);
    }

    /**
     * @description Key에 해당하는 Value를 가져온다.
     * @param  key 가져올 값의 key
     * @return key에 해당하는 value
     */
	public Object get(String key) {
		return row.get(key);
	}


    /**
     * @description Key에 해당하는 Value를 가져온다.
     *              해당 key가 존재하지 않거나, key의 value가 null일 경우에는 defaultValue를 반환한다.
     * @param key 가져올 값의 key
     * @param defaultValue 리턴 값이 NULL일 경우 넘겨줘야 할 값
     * @return key에 해당하는 value
     */
    public Object get(String key, Object defaultValue) {
        Object obj = row.get(key);
        return obj == null ? defaultValue : obj;
    }

    /**
     * @description row에 Map을 추가
     * @param key Map key
     * @param value Map Value
     * @return 추가된 row
     */
    public Object put(String key, Object value) {
		return row.put(key, value);
    }

    /**
     * @description row에 Map을 추가
     */
    public void clear() {
		row.clear();
	}

}