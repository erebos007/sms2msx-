import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.program.model.listing.*;
import java.io.*;
import java.util.HexFormat;
public class ExportBank extends GhidraScript {
  public void run() throws Exception {
    String[] args = getScriptArgs();
    DecompInterface dec = new DecompInterface();
    if (!dec.openProgram(currentProgram)) throw new Exception(dec.getLastMessage());
    try (PrintWriter w = new PrintWriter(args[0]); PrintWriter c = new PrintWriter(args[0]+".pseudo.txt")) {
      for(int j=1; j<args.length; j++) {
        var a=toAddr(Integer.parseInt(args[j],16));
        if(!disassemble(a) && getInstructionAt(a)==null) throw new Exception("undecodable "+a);
        Function f=getFunctionAt(a); if(f==null) f=createFunction(a,null);
        if(f==null) throw new Exception("function missing "+a);
        var it=currentProgram.getListing().getInstructions(f.getBody(),true);
        while(it.hasNext()) {
          Instruction i=it.next();
          String pc=Long.toHexString(i.getAddress().getOffset());
          w.printf("I\t%s\t%s\t%s\t%s\n",args[j],pc,HexFormat.of().formatHex(i.getBytes()),i.toString().replace('\t',' '));
          for(var r:i.getReferencesFrom()) w.printf("R\t%s\t%s\t%s\t%s\n",args[j],pc,r.getReferenceType(),Long.toHexString(r.getToAddress().getOffset()));
        }
        DecompileResults r=dec.decompileFunction(f,30,monitor);
        c.println("ENTRY "+args[j]); c.println(r.decompileCompleted()?r.getDecompiledFunction().getC():"UNAVAILABLE: "+r.getErrorMessage());
      }
      if(w.checkError()||c.checkError()) throw new IOException("export write failure");
    } finally {dec.dispose();}
  }
}
