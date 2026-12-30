import QtQuick
import QtTest
import "../Protocol.js" as Protocol

TestCase {
    name: "VitalsProtocol"

    function sample() {
        return {v:1, at:9001, values:[null,40,0,50,null,0,42,123,456,7050,0],
            alerts:[0,1,2,0,0], estimated:false}
    }
    function read(obj) { return Protocol.decode(JSON.stringify(obj)) }
    function test_zeroAndMissing() {
        const data = read(sample())
        compare(data.values[0], null)
        compare(data.values[2], 0)
        compare(data.alerts[2], 2)
    }
    function test_versionMismatch() {
        let errors = 0
        const mismatch = () => { errors++ }
        compare(Protocol.decode("{", mismatch), null)
        verify(Protocol.decode(JSON.stringify(sample()), mismatch))
        compare(errors, 0)
        compare(Protocol.decode(JSON.stringify({v:2, top:[]}), mismatch), null)
        compare(errors, 1)
    }
    function test_invalidFrames() {
        for (const line of ["", "null", "42", "[]", "{", "x".repeat(4097)])
            compare(Protocol.decode(line), null)
        for (const prop of [{at:-1}, {v:2}, {estimated:0}, {alerts:[0]}, {alerts:[0,0,3,0,0]},
                            {values:[]}, {top:[[42,1,2]]}, {top:[["x",0,2]]},
                            {top:[["x".repeat(65),1,2]]}, {top:Array(6).fill(["x",1,2])}])
            compare(read(Object.assign(sample(), prop)), null)
        const bad = sample()
        bad.values[0] = 101
        compare(read(bad), null)
    }
    function test_markup() {
        const name = "<img src='https://example.invalid/a'>"
        const result = read({v:1, top:[[name+"\n",42,1]]})
        compare(result.top[0][0], name+" ")
        verify(!Protocol.plain(name).includes("<"))
        compare(Protocol.metrics([name, "cpu", "cpu"]).join(","), "cpu")
        compare(Protocol.metrics(["gpu", "memory"]).join(","), "gpu,memory")
    }
}
