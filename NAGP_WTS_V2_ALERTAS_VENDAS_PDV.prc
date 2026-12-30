CREATE OR REPLACE PROCEDURE NAGP_WTS_V2_ALERTAS_VENDAS_PDV (
    psNroTelefone IN VARCHAR2,
    psAPIKey      IN VARCHAR2,
    pnMinutos     IN NUMBER DEFAULT 120
) IS

    vnLixo VARCHAR2(32767);
    vsText CLOB;
    vsURL  VARCHAR2(32767);
    vnQtd  NUMBER := 0;
    vValorDia VARCHAR2(1000);
    vValorBI  VARCHAR2(1000);
    vDta VARCHAR2(100);

BEGIN
  
    SELECT TO_CHAR(SYSDATE, 'HH24') INTO vDta FROM DUAL;
    
    IF vDta BETWEEN 7 AND 21 THEN -- Se for entre 7hrs ate 23:59

    vsText := '%F0%9F%9A%A8%20*Alerta:%20Atualizacao%20de%20Vendas%20PDV*%0A%0A';

    FOR a IN (
        SELECT A.LOJA,
               'R$ ' || TO_CHAR(
                   SUM(A.VALOR),
                   'FM999G999G990D90',
                   'NLS_NUMERIC_CHARACTERS='',.'''
               ) AS VALOR,
               MAX(A.DTAULTATUALIZACAO) AS ULTIMA_ATUALIZACAO,
               ROUND(
                   (SYSDATE - MAX(A.DTAULTATUALIZACAO)) * 1440,
                   0
               ) AS MINUTOS_SEM_ATUALIZACAO
          FROM CONSINCO.VENDAS_PDV A
         WHERE A.DTAMOVIMENTO >=
               CASE
                   WHEN TO_NUMBER(TO_CHAR(SYSDATE, 'HH24')) <= 3
                   THEN TRUNC(SYSDATE) - 1
                   ELSE TRUNC(SYSDATE)
               END
         GROUP BY A.LOJA
        HAVING MAX(A.DTAULTATUALIZACAO) <=
               SYSDATE - (pnMinutos / 1440)
         ORDER BY A.LOJA
    ) LOOP

        vnQtd := vnQtd + 1;

        IF vnQtd > 1 THEN
            vsText := vsText || '%0A%0A';
        END IF;

        vsText := vsText ||
            '%F0%9F%8F%AC%20*Loja:%20' || a.LOJA ||
            '*%0A' ||
            '%F0%9F%92%B0%20Valor%20acumulado:%20' || a.VALOR ||
            '%0A' ||
            '%F0%9F%95%92%20Ultima%20atualizacao:%20' ||
            TO_CHAR(a.ULTIMA_ATUALIZACAO, 'DD/MM/YYYY HH24:MI') ||
            '%0A' ||
            '%E2%9A%A0%EF%B8%8F%20Tempo%20sem%20atualizar:%20' ||
            a.MINUTOS_SEM_ATUALIZACAO || '%20minutos';

    END LOOP;

    -- Envia somente se encontrar lojas sem atualização
    IF vnQtd > 0 THEN

        vsText := vsText || '%0A%0A1.%20Verificar%20comunicacao%20dos%20checkouts.'||
                            '%0A2.%20Validar%20as%20vendas%20pendentes%20com%20a%20loja.'||
                            '%0A3.%20Enviar%20o%20total%20das%20vendas%20para%20o%20Sr.%20Milton.';

        vsUrl := 'http://api.textmebot.com/send.php?recipient=+'||psNroTelefone||'&text=' || REPLACE(vsText, ' ','%20') || '&apikey='||psAPIKey; -- Whatsapp 

        vnLixo := UTL_HTTP.REQUEST(vsURL);

    END IF;
    
    END IF;

END NAGP_WTS_V2_ALERTAS_VENDAS_PDV;

