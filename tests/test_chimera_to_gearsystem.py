import json
import tempfile
import unittest
import zipfile
from pathlib import Path

from tools.chimera_to_gearsystem import ConversionError, compile_movie


class ChimeraToGearsystemTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.core = self.root / "waterbox.config"
        self.core.write_text(json.dumps({
            "machineSetting":"system",
            "machines":[{"id":"SMS","when":["sms"],"input":{
                "axes":[{"name":"P1 X","min":0,"max":65535,"neutral":32768}],
                "buttons":["Power","Reset","Pause","P1 Up","P1 Down","P1 Left","P1 Right",
                           "P1 Button 1","P1 Button 2","P2 Up","P2 Down","P2 Left","P2 Right",
                           "P2 Button 1","P2 Button 2"]}}]
        }),encoding="utf-8")

    def tearDown(self):
        self.temp.cleanup()

    def movie(self, rows, port1="pad"):
        path=self.root/"movie.chimeraProject"
        project={"settings":{"system":"sms","port1":port1,"port2":"pad"},
                 "core":{"name":"Gearsystem","version":"test"},
                 "inputs":{"columns":[["Power","Reset","Pause"],
                    ["P1 X","P1 Up","P1 Down","P1 Left","P1 Right","P1 Button 1","P1 Button 2"],
                    ["P2 Up","P2 Down","P2 Left","P2 Right","P2 Button 1","P2 Button 2"]]}}
        with zipfile.ZipFile(path,"w") as z:
            z.writestr("project.json",json.dumps(project))
            z.writestr("input.input","\n".join(rows)+"\n")
        return path

    def test_frame_exact_press_release_and_terminal_wait(self):
        p=self.movie(["|...|32768,......|......|",
                      "|...|32768,1.....|......|",
                      "|...|32768,1.....|......|",
                      "|...|32768,......|......|"])
        scenario,analog=compile_movie(p,self.core,"synthetic")
        self.assertEqual(scenario["steps"],[
            {"type":"wait_frames","frames":1,"label":"advance to Chimera frame 1"},
            {"type":"capture","label":"before-input-frame-1","frame_boundary":1,"video_frame_index":0},
            {"type":"macro","label":"apply Chimera input at frame 1","player":1,"commands":[{"press":"up"}]},
            {"type":"wait_frames","frames":2,"label":"advance to Chimera frame 3"},
            {"type":"capture","label":"before-input-frame-3","frame_boundary":3,"video_frame_index":2},
            {"type":"macro","label":"apply Chimera input at frame 3","player":1,"commands":[{"release":"up"}]},
            {"type":"wait_frames","frames":1,"label":"finish terminal input frame range"},
            {"type":"capture","label":"after-final-movie-frame","frame_boundary":4,"video_frame_index":None}])
        self.assertEqual(scenario["source_movie"]["frame_count"],4)
        self.assertEqual(len(analog["frames"]),4)

    def test_simultaneous_p2_and_button_mapping(self):
        p=self.movie(["|...|32768,......|......|",
                      "|...|32768,....1.|....1.|",
                      "|...|32768,......|......|"])
        scenario,_=compile_movie(p,self.core,"synthetic")
        macros=[x["commands"] for x in scenario["steps"] if x["type"]=="macro"]
        self.assertEqual(macros,[
            [{"press":"1"},{"press":"1","player":2}],
            [{"release":"1"},{"release":"1","player":2}]])

    def test_rejects_active_console_button(self):
        p=self.movie(["|1..|32768,......|......|"])
        with self.assertRaises(ConversionError):
            compile_movie(p,self.core,"synthetic")

    def test_rejects_active_analog_device(self):
        p=self.movie(["|...|1000,......|......|"],port1="light_phaser")
        with self.assertRaises(ConversionError):
            compile_movie(p,self.core,"synthetic")


if __name__=="__main__":
    unittest.main()
